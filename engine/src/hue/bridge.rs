//! Only the local bridge protocol lives here. No general-purpose light or
//! configuration writes, HTTP fallback, redirect handling or cloud discovery.
use super::{lights::Channel, Result};
use http_body_util::{BodyExt, Full, Limited};
use hyper::{body::Bytes, client::conn::http1, Request};
use hyper_util::rt::TokioIo;
use mdns_sd::{ServiceDaemon, ServiceEvent};
use serde::{Deserialize, Serialize};
use std::{net::Ipv4Addr, sync::Arc, time::Duration};
use tokio::{
    net::{TcpStream, UdpSocket},
    time::timeout,
};
use tokio_rustls::{
    rustls::{
        self,
        client::danger::{HandshakeSignatureValid, ServerCertVerified, ServerCertVerifier},
        crypto,
        pki_types::{pem::PemObject, CertificateDer, ServerName, UnixTime},
        ClientConfig, DigitallySignedStruct, RootCertStore, SignatureScheme,
    },
    TlsConnector,
};
use webrtc_dtls::{cipher_suite::CipherSuiteId, config::Config, conn::DTLSConn};

const NETWORK: &str = "Couldn’t reach Hue. Check that the bridge is on this network.";
const PAIR: &str = "Press the bridge button and try pairing again.";
const PROTOCOL: &str = "Couldn’t read Hue Entertainment data.";
const START: &str = "Couldn’t start Hue. Check whether another app is syncing.";
const TRUST: &str = "Couldn’t verify this Hue bridge.";
pub(super) const AUTHORIZE: &str = "Hue authorization required. Pair this bridge again.";
const AREAS: &str = "/clip/v2/resource/entertainment_configuration";

#[derive(Clone)]
pub(super) struct Bridge {
    pub id: String,
    pub name: String,
    ip: Ipv4Addr,
}
pub(super) async fn discover() -> Result<Vec<Bridge>> {
    let daemon = ServiceDaemon::new().map_err(|_| NETWORK)?;
    let mut bridges = Vec::new();
    if let Ok(events) = daemon.browse("_hue._tcp.local.") {
        let _ = timeout(Duration::from_secs(3), async {
            while let Ok(event) = events.recv_async().await {
                let ServiceEvent::ServiceResolved(info) = event else {
                    continue;
                };
                let Some(id) = info.get_property_val_str("bridgeid") else {
                    continue;
                };
                if id.len() != 16
                    || !id.bytes().all(|b| b.is_ascii_hexdigit())
                    || bridges
                        .iter()
                        .any(|b: &Bridge| b.id.eq_ignore_ascii_case(id))
                {
                    continue;
                }
                if let Some(&ip) = info
                    .get_addresses_v4()
                    .into_iter()
                    .find(|ip| ip.is_private() || ip.is_link_local())
                {
                    bridges.push(Bridge {
                        id: id.to_ascii_lowercase(),
                        ip,
                        name: info
                            .get_fullname()
                            .split("._hue.")
                            .next()
                            .unwrap_or("Hue Bridge")
                            .to_string(),
                    });
                }
            }
        })
        .await;
    }
    let _ = daemon.shutdown();
    bridges.sort_by(|a, b| a.name.cmp(&b.name));
    if bridges.is_empty() {
        Err("No Hue bridge found. Check local network access and try again.")
    } else {
        Ok(bridges)
    }
}

// Hue certificates identify the bridge by its ID, not by its DHCP address.
// Trust only the two Hue roots published in the Hue HTTPS application guide.
#[derive(Debug)]
struct HueVerifier {
    id: String,
    roots: RootCertStore,
    algorithms: crypto::WebPkiSupportedAlgorithms,
}
impl ServerCertVerifier for HueVerifier {
    fn verify_server_cert(
        &self,
        leaf: &CertificateDer<'_>,
        chain: &[CertificateDer<'_>],
        _: &ServerName<'_>,
        _: &[u8],
        now: UnixTime,
    ) -> std::result::Result<ServerCertVerified, rustls::Error> {
        let parsed = rustls::server::ParsedCertificate::try_from(leaf)?;
        rustls::client::verify_server_cert_signed_by_trust_anchor(
            &parsed,
            &self.roots,
            chain,
            now,
            self.algorithms.all,
        )?;
        let (_, cert) = x509_parser::parse_x509_certificate(leaf).map_err(|_| {
            rustls::Error::InvalidCertificate(rustls::CertificateError::BadEncoding)
        })?;
        let name = cert
            .subject()
            .iter_common_name()
            .next()
            .and_then(|cn| cn.as_str().ok());
        if !name.is_some_and(|v| v.eq_ignore_ascii_case(&self.id)) {
            return Err(rustls::Error::InvalidCertificate(
                rustls::CertificateError::NotValidForName,
            ));
        }
        Ok(ServerCertVerified::assertion())
    }
    fn verify_tls12_signature(
        &self,
        msg: &[u8],
        cert: &CertificateDer<'_>,
        sig: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, rustls::Error> {
        crypto::verify_tls12_signature(msg, cert, sig, &self.algorithms)
    }
    fn verify_tls13_signature(
        &self,
        msg: &[u8],
        cert: &CertificateDer<'_>,
        sig: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, rustls::Error> {
        crypto::verify_tls13_signature(msg, cert, sig, &self.algorithms)
    }
    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        self.algorithms.supported_schemes()
    }
}

#[derive(Deserialize, Serialize)]
pub(super) struct Keys {
    username: String,
    clientkey: String,
}

#[derive(Deserialize)]
pub(super) struct Area {
    pub id: String,
    pub metadata: Metadata,
    pub channels: Vec<Channel>,
    pub status: String,
    active_streamer: Option<Owner>,
}
#[derive(Deserialize)]
pub(super) struct Metadata {
    pub name: String,
}
#[derive(Deserialize)]
struct Owner {
    rid: String,
}
#[derive(Deserialize)]
struct Areas {
    data: Vec<Area>,
}

pub(super) fn valid_id(id: &str) -> bool {
    id.len() == 36
        && id.bytes().enumerate().all(|(i, b)| {
            if matches!(i, 8 | 13 | 18 | 23) {
                b == b'-'
            } else {
                b.is_ascii_hexdigit()
            }
        })
}

impl Area {
    pub fn usable(&self) -> bool {
        valid_id(&self.id) && (1..=64).contains(&self.channels.len())
    }
}

enum Operation<'a> {
    Pair,
    Identity,
    List,
    Read(&'a str),
    Start(&'a str),
    Stop(&'a str),
}
impl Bridge {
    fn tls(&self) -> Result<TlsConnector> {
        // Hue uses classic ECDSA bridge certificates and DTLS-PSK. Keep a
        // single native crypto provider across the two portable builds.
        #[allow(deprecated)] // ring lacks post-quantum key exchange
        let provider = crypto::ring::default_provider();
        let builder = ClientConfig::builder_with_provider(Arc::new(provider))
            .with_safe_default_protocol_versions()
            .map_err(|_| TRUST)?;
        let mut roots = RootCertStore::empty();
        for cert in CertificateDer::pem_slice_iter(include_bytes!("bridge-ca.crt")) {
            roots.add(cert.map_err(|_| TRUST)?).map_err(|_| TRUST)?;
        }
        let verifier = HueVerifier {
            id: self.id.clone(),
            roots,
            algorithms: builder.crypto_provider().signature_verification_algorithms,
        };
        let config = builder
            .dangerous()
            .with_custom_certificate_verifier(Arc::new(verifier))
            .with_no_client_auth();
        Ok(TlsConnector::from(Arc::new(config)))
    }

    async fn request(&self, op: Operation<'_>, key: Option<&Keys>) -> Result<(String, Bytes)> {
        timeout(Duration::from_secs(3), async {
            let (method, path, payload) = match op {
                Operation::Pair => (
                    "POST",
                    "/api".to_owned(),
                    r#"{"devicetype":"Psykadelia#desktop","generateclientkey":true}"#,
                ),
                Operation::Identity => ("GET", "/auth/v1".to_owned(), ""),
                Operation::List => ("GET", AREAS.to_owned(), ""),
                Operation::Read(id) | Operation::Start(id) | Operation::Stop(id) => {
                    if !valid_id(id) {
                        return Err(PROTOCOL);
                    }
                    let path = format!("{AREAS}/{id}");
                    match op {
                        Operation::Read(_) => ("GET", path, ""),
                        Operation::Start(_) => ("PUT", path, r#"{"action":"start"}"#),
                        _ => ("PUT", path, r#"{"action":"stop"}"#),
                    }
                }
            };
            let stream = TcpStream::connect((self.ip, 443))
                .await
                .map_err(|_| NETWORK)?;
            let tls = self
                .tls()?
                .connect(ServerName::IpAddress(self.ip.into()), stream)
                .await
                .map_err(|_| TRUST)?;
            let (mut send, conn) = http1::handshake(TokioIo::new(tls))
                .await
                .map_err(|_| NETWORK)?;
            tokio::spawn(async move {
                let _ = conn.await;
            });
            let mut req = Request::builder()
                .method(method)
                .uri(path)
                .header("host", self.ip.to_string())
                .header("connection", "close")
                .header("content-type", "application/json");
            if let Some(keys) = key {
                req = req.header("hue-application-key", &keys.username)
            }
            let req = req
                .body(Full::new(Bytes::from_static(payload.as_bytes())))
                .map_err(|_| PROTOCOL)?;
            let reply = send.send_request(req).await.map_err(|_| NETWORK)?;
            if !reply.status().is_success() {
                return Err(match reply.status().as_u16() {
                    401 | 403 => AUTHORIZE,
                    _ => NETWORK,
                });
            }
            let owner = reply
                .headers()
                .get("hue-application-id")
                .and_then(|v| v.to_str().ok())
                .unwrap_or("")
                .to_owned();
            let bytes = Limited::new(reply.into_body(), 1024 * 1024)
                .collect()
                .await
                .map_err(|_| PROTOCOL)?
                .to_bytes();
            Ok((owner, bytes))
        })
        .await
        .map_err(|_| NETWORK)?
    }
    pub async fn pair(&self) -> Result<Keys> {
        #[derive(Deserialize)]
        struct Pair {
            success: Keys,
        }
        let (_, bytes) = self.request(Operation::Pair, None).await?;
        let [reply]: [Pair; 1] = serde_json::from_slice(&bytes).map_err(|_| PAIR)?;
        reply.success.psk()?;
        Ok(reply.success)
    }
}

#[test]
fn build_https_config_offline() {
    let bridge = Bridge {
        id: "001788fffe123456".into(),
        name: "Example".into(),
        ip: Ipv4Addr::LOCALHOST,
    };
    bridge.tls().unwrap();
    assert_eq!(
        CertificateDer::pem_slice_iter(include_bytes!("bridge-ca.crt")).count(),
        2
    );
}

impl Keys {
    fn stream_config(&self) -> Result<Config> {
        let psk = self.psk()?;
        Ok(Config {
            psk: Some(Arc::new(move |_| Ok(psk.clone()))),
            psk_identity_hint: Some(self.username.as_bytes().to_vec()),
            cipher_suites: vec![CipherSuiteId::Tls_Psk_With_Aes_128_Gcm_Sha256],
            ..Default::default()
        })
    }

    fn psk(&self) -> Result<Vec<u8>> {
        let hex = &self.clientkey;
        if self.username.is_empty()
            || hex.len() != 32
            || !hex.bytes().all(|b| b.is_ascii_hexdigit())
        {
            return Err(PAIR);
        }
        (0..32)
            .step_by(2)
            .map(|i| u8::from_str_radix(&hex[i..i + 2], 16).map_err(|_| PAIR))
            .collect()
    }
}

pub(super) struct Client {
    bridge: Bridge,
    keys: Keys,
    owner: String,
}
impl Client {
    pub fn bridge_id(&self) -> &str {
        &self.bridge.id
    }

    // Refresh can move the current credentials into a new authenticated
    // connection. Never reuse them for a different discovered endpoint.
    pub fn into_keys_for(self, bridge: &Bridge) -> Option<Keys> {
        (self.bridge.id == bridge.id && self.bridge.ip == bridge.ip).then_some(self.keys)
    }

    pub async fn connect(bridge: Bridge, keys: Keys) -> Result<Self> {
        let (owner, _) = bridge.request(Operation::Identity, Some(&keys)).await?;
        if owner.is_empty() {
            return Err(PROTOCOL);
        }
        Ok(Self {
            bridge,
            keys,
            owner,
        })
    }

    async fn get(&self, op: Operation<'_>) -> Result<Areas> {
        let (_, bytes) = self.bridge.request(op, Some(&self.keys)).await?;
        serde_json::from_slice(&bytes).map_err(|_| PROTOCOL)
    }
    pub async fn areas(&self) -> Result<Vec<Area>> {
        Ok(self.get(Operation::List).await?.data)
    }
    pub async fn owns(&self, id: &str) -> Result<bool> {
        let list = self.get(Operation::Read(id)).await?;
        Ok(list.data.iter().any(|a| {
            a.id == id
                && a.status == "active"
                && a.active_streamer
                    .as_ref()
                    .is_some_and(|s| s.rid == self.owner)
        }))
    }
    pub async fn start(&self, id: &str) -> Result<Area> {
        let areas = self.areas().await?;
        if areas
            .iter()
            .any(|a| a.status != "inactive" || a.active_streamer.is_some())
        {
            return Err("Hue is already in use. Stop the other sync session first.");
        }
        let area = areas
            .into_iter()
            .find(|a| a.id == id && a.usable())
            .ok_or("Refresh Hue to choose an existing area.")?;
        let (_, bytes) = self
            .bridge
            .request(Operation::Start(id), Some(&self.keys))
            .await?;
        let result: serde_json::Value = serde_json::from_slice(&bytes).map_err(|_| START)?;
        if !result["errors"]
            .as_array()
            .is_some_and(|errors| errors.is_empty())
        {
            return Err(START);
        }
        Ok(area)
    }
    pub async fn stop_owned(&self, id: &str) {
        if matches!(self.owns(id).await, Ok(true)) {
            let _ = self
                .bridge
                .request(Operation::Stop(id), Some(&self.keys))
                .await;
        }
    }
    pub async fn stream(&self) -> Result<DTLSConn> {
        let socket = UdpSocket::bind((Ipv4Addr::UNSPECIFIED, 0))
            .await
            .map_err(|_| NETWORK)?;
        socket
            .connect((self.bridge.ip, 2100))
            .await
            .map_err(|_| NETWORK)?;
        timeout(
            Duration::from_secs(4),
            DTLSConn::new(Arc::new(socket), self.keys.stream_config()?, true, None),
        )
        .await
        .map_err(|_| START)?
        .map_err(|_| START)
    }
}

#[test]
fn resume_requires_the_saved_bridge_even_if_names_or_addresses_change() {
    let saved = super::Preferences {
        bridge: "001788fffe123456".into(),
        ..Default::default()
    };
    let mut other = Bridge {
        id: "001788fffe123457".into(),
        name: "Home".into(),
        ip: Ipv4Addr::LOCALHOST,
    };
    assert!(saved.saved_bridge(vec![other.clone()]).is_none());
    let mut found = other.clone();
    found.id = saved.bridge.clone();
    found.name = "Renamed".into();
    other.ip = Ipv4Addr::UNSPECIFIED;
    assert_eq!(
        saved.saved_bridge(vec![other, found]).unwrap().id,
        saved.bridge
    );
}

#[test]
fn refresh_reuses_keys_only_for_the_same_bridge_and_address() {
    let bridge = Bridge {
        id: "001788fffe123456".into(),
        name: "Example".into(),
        ip: Ipv4Addr::LOCALHOST,
    };
    let client = || Client {
        bridge: bridge.clone(),
        keys: Keys {
            username: "fixture".into(),
            clientkey: "ab".repeat(16),
        },
        owner: "fixture".into(),
    };
    let mut found = bridge.clone();
    found.name = "Renamed".into();
    assert!(client().into_keys_for(&found).is_some());
    found.ip = Ipv4Addr::UNSPECIFIED;
    assert!(client().into_keys_for(&found).is_none());
    found.ip = bridge.ip;
    found.id = "001788fffe123457".into();
    assert!(client().into_keys_for(&found).is_none());
}

#[tokio::test]
async fn encrypted_frame_reaches_simulated_lamp_in_memory() {
    use super::lights::{Level, Room, Score};
    // An in-memory datagram pipe uses no network interfaces or real credentials.
    let (a, b) = webrtc_util::conn::conn_pipe::pipe();
    let fixture = Keys {
        username: "fixture".into(),
        clientkey: "ab".repeat(16),
    };
    let receiver = Config {
        psk: Some(Arc::new(|identity| {
            assert_eq!(identity, b"fixture");
            Ok(vec![0xab; 16])
        })),
        cipher_suites: vec![CipherSuiteId::Tls_Psk_With_Aes_128_Gcm_Sha256],
        ..Default::default()
    };
    let (client, server) = timeout(Duration::from_secs(4), async {
        tokio::try_join!(
            DTLSConn::new(Arc::new(a), fixture.stream_config().unwrap(), true, None),
            DTLSConn::new(Arc::new(b), receiver, false, None)
        )
    })
    .await
    .unwrap()
    .unwrap();
    let input = crate::Input::start();
    let channel = Channel {
        channel_id: 4,
        position: Default::default(),
    };
    let mut room = Room::new(
        "12345678-90ab-cdef-1234-567890abcdef",
        &[channel],
        Level::Medium,
    );
    let frame = room.next(&Score::latest(&input.shared), Default::default(), 0.025);
    let mut buf = [0; 128];
    client
        .write(frame, Some(Duration::from_secs(1)))
        .await
        .unwrap();
    let n = server
        .read(&mut buf, Some(Duration::from_secs(1)))
        .await
        .unwrap();
    assert_eq!(&buf[..n], frame);
    client.close().await.unwrap();
    let _ = server.close().await;
}
