#[cfg(windows)]
fn main() {
    use std::{env, fs, path::PathBuf, process::Command};
    if env::var_os("CARGO_FEATURE_WINDOWS_APP").is_none() {
        return;
    }
    let out = PathBuf::from(env::var_os("OUT_DIR").unwrap());
    let resources = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../Resources");
    let icon = resources.join("AppIcon.icns");
    let manifest = resources.join("windows.manifest");
    println!("cargo:rerun-if-changed={}", icon.display());
    println!("cargo:rerun-if-changed={}", manifest.display());

    // ICNS already contains native-size PNGs. Repackage those exact images as ICO.
    let icns = fs::read(icon).unwrap();
    let mut images = Vec::new();
    let mut data = &icns[8..];
    while !data.is_empty() {
        let size = u32::from_be_bytes(data[4..8].try_into().unwrap()) as usize;
        if matches!(&data[..4], b"ic11" | b"ic12" | b"ic07" | b"ic08") {
            let png = &data[8..size];
            assert_eq!(&png[..4], b"\x89PNG");
            images.push((u32::from_be_bytes(png[16..20].try_into().unwrap()), png));
        }
        data = &data[size..];
    }
    assert!(!images.is_empty());
    let mut ico = vec![0, 0, 1, 0, images.len() as u8, 0];
    let mut offset = 6 + images.len() as u32 * 16;
    for &(width, png) in &images {
        ico.extend([width as u8, width as u8, 0, 0, 1, 0, 32, 0]);
        ico.extend((png.len() as u32).to_le_bytes());
        ico.extend(offset.to_le_bytes());
        offset += png.len() as u32;
    }
    for (_, png) in images {
        ico.extend_from_slice(png);
    }
    fs::write(out.join("app.ico"), ico).unwrap();
    println!("cargo:rerun-if-env-changed=PSYKADELIA_VERSION");
    let version =
        env::var("PSYKADELIA_VERSION").unwrap_or_else(|_| env!("CARGO_PKG_VERSION").into());
    assert!(
        version.split('.').count() == 3
            && version.split('.').all(|part| part.parse::<u16>().is_ok()),
        "Expected version X.Y.Z"
    );
    let template = fs::read_to_string(manifest).unwrap();
    fs::write(
        out.join("app.manifest"),
        template.replace("@VERSION@", &version),
    )
    .unwrap();
    let numbers = version.replace('.', ",");
    fs::write(
        out.join("app.rc"),
        format!(
            r#"
1 ICON "app.ico"
1 24 "app.manifest"
1 VERSIONINFO
FILEVERSION {numbers},0
PRODUCTVERSION {numbers},0
FILEOS 0x40004
FILETYPE 1
BEGIN
 BLOCK "StringFileInfo"
 BEGIN
  BLOCK "040904B0"
  BEGIN
   VALUE "FileDescription", "Psykadelia"
   VALUE "ProductName", "Psykadelia"
   VALUE "FileVersion", "{version}"
   VALUE "ProductVersion", "{version}"
   VALUE "OriginalFilename", "Psykadelia.exe"
  END
 END
 BLOCK "VarFileInfo"
 BEGIN
  VALUE "Translation", 0x409, 1200
 END
END
"#
        ),
    )
    .unwrap();
    let sdk = PathBuf::from(env::var_os("ProgramFiles(x86)").unwrap()).join("Windows Kits/10/bin");
    let rc = fs::read_dir(sdk)
        .into_iter()
        .flatten()
        .flatten()
        .map(|d| d.path().join("x64/rc.exe"))
        .filter(|p| p.exists())
        .max()
        .unwrap_or_else(|| "rc.exe".into());
    let status = Command::new(rc)
        .current_dir(&out)
        .args(["/nologo", "app.rc"])
        .status()
        .expect("Install the Windows SDK resource compiler");
    assert!(status.success());
    println!(
        "cargo:rustc-link-arg-bin=Psykadelia={}",
        out.join("app.res").display()
    );
    println!("cargo:rustc-link-arg-bin=Psykadelia=/MANIFEST:NO");
    println!("cargo:rustc-link-arg-bin=Psykadelia=/PDBALTPATH:%_PDB%");
}
#[cfg(not(windows))]
fn main() {}
