//! Same-queue DX12 handoff. Wgpu finishes each eye as a render target.
//! KHR_D3D12_enable requires RENDER_TARGET at both acquire and release.
//! No readback, cross-adapter sharing or assumptions about COMMON promotion.
use super::runtime::Result;
use std::{
    mem::ManuallyDrop,
    thread,
    time::{Duration, Instant},
};
use windows::{
    core::Interface,
    Win32::{
        Foundation::HWND,
        Graphics::{
            Direct3D12::*,
            Dxgi::{Common::*, *},
        },
    },
};

struct Slot {
    allocator: ID3D12CommandAllocator,
    list: ID3D12GraphicsCommandList,
    pending: u64,
}

pub(super) struct Transfer {
    queue: ID3D12CommandQueue,
    sources: [ID3D12Resource; 2],
    slots: Vec<Slot>,
    fence: ID3D12Fence,
    serial: u64,
    mirror: Option<IDXGISwapChain3>,
    last: Instant,
}

unsafe fn mirror(
    queue: &ID3D12CommandQueue,
    window: isize,
    format: DXGI_FORMAT,
    size: [u32; 2],
) -> windows::core::Result<IDXGISwapChain3> {
    let factory: IDXGIFactory2 = CreateDXGIFactory2(Default::default())?;
    let desc = DXGI_SWAP_CHAIN_DESC1 {
        Width: size[0],
        Height: size[1],
        Format: format,
        SampleDesc: DXGI_SAMPLE_DESC {
            Count: 1,
            Quality: 0,
        },
        BufferCount: 3,
        BufferUsage: DXGI_USAGE_RENDER_TARGET_OUTPUT,
        SwapEffect: DXGI_SWAP_EFFECT_FLIP_DISCARD,
        Scaling: DXGI_SCALING_STRETCH,
        ..Default::default()
    };
    let hwnd = HWND(window as _);
    let chain = factory.CreateSwapChainForHwnd(queue, hwnd, &desc, None, None)?;
    let _ = factory.MakeWindowAssociation(hwnd, DXGI_MWA_NO_ALT_ENTER);
    chain.cast()
}

unsafe fn transition(
    list: &ID3D12GraphicsCommandList,
    r: &ID3D12Resource,
    before: D3D12_RESOURCE_STATES,
    after: D3D12_RESOURCE_STATES,
) {
    let mut barrier = D3D12_RESOURCE_BARRIER {
        Type: D3D12_RESOURCE_BARRIER_TYPE_TRANSITION,
        Flags: D3D12_RESOURCE_BARRIER_FLAG_NONE,
        Anonymous: D3D12_RESOURCE_BARRIER_0 {
            Transition: ManuallyDrop::new(D3D12_RESOURCE_TRANSITION_BARRIER {
                pResource: ManuallyDrop::new(Some(r.clone())),
                Subresource: D3D12_RESOURCE_BARRIER_ALL_SUBRESOURCES,
                StateBefore: before,
                StateAfter: after,
            }),
        },
    };
    list.ResourceBarrier(std::slice::from_ref(&barrier));
    ManuallyDrop::drop(&mut (*barrier.Anonymous.Transition).pResource);
}

impl Transfer {
    pub(super) unsafe fn new(
        device: &ID3D12Device,
        queue: ID3D12CommandQueue,
        eyes: &[wgpu::Texture; 2],
        window: isize,
        format: DXGI_FORMAT,
    ) -> Result<Self> {
        let sources = eyes.each_ref().map(|tex| {
            tex.as_hal::<wgpu::hal::api::Dx12, _, _>(|t| t.unwrap().raw_resource().clone())
        });
        let mut slots = Vec::new();
        for _ in 0..3 {
            let allocator: ID3D12CommandAllocator =
                device.CreateCommandAllocator(D3D12_COMMAND_LIST_TYPE_DIRECT)?;
            let list: ID3D12GraphicsCommandList =
                device.CreateCommandList(0, D3D12_COMMAND_LIST_TYPE_DIRECT, &allocator, None)?;
            list.Close()?;
            slots.push(Slot {
                allocator,
                list,
                pending: 0,
            });
        }
        let mirror = mirror(&queue, window, format, [eyes[0].width(), eyes[0].height()]).ok();
        Ok(Self {
            queue,
            sources,
            slots,
            serial: 0,
            fence: device.CreateFence(0, D3D12_FENCE_FLAG_NONE)?,
            mirror,
            last: Instant::now(),
        })
    }

    pub(super) fn can_mirror(&self) -> bool {
        self.mirror.is_some()
    }

    pub(super) unsafe fn send(&mut self, targets: [&ID3D12Resource; 2], show: bool) -> Result<()> {
        let slot = &mut self.slots[(self.serial % 3) as usize];
        wait(&self.fence, slot.pending)?;
        slot.allocator.Reset()?;
        let list = &slot.list;
        list.Reset(&slot.allocator, None)?;
        let mirror = self
            .mirror
            .as_ref()
            .filter(|_| show && self.last.elapsed() >= Duration::from_millis(32));
        let display = mirror.and_then(|m| {
            m.GetBuffer::<ID3D12Resource>(m.GetCurrentBackBufferIndex())
                .ok()
        });
        let rt = D3D12_RESOURCE_STATE_RENDER_TARGET;
        let src = D3D12_RESOURCE_STATE_COPY_SOURCE;
        let dst = D3D12_RESOURCE_STATE_COPY_DEST;
        for (i, to) in targets.into_iter().enumerate() {
            let from = &self.sources[i];
            transition(list, from, rt, src);
            transition(list, to, rt, dst);
            list.CopyResource(to, from);
            transition(list, to, dst, rt);
            if let (0, Some(buffer)) = (i, &display) {
                transition(list, buffer, D3D12_RESOURCE_STATE_PRESENT, dst);
                list.CopyResource(buffer, from);
                transition(list, buffer, dst, D3D12_RESOURCE_STATE_PRESENT);
            }
            transition(list, from, src, rt);
        }
        list.Close()?;
        self.queue.ExecuteCommandLists(&[Some(list.cast()?)]);
        self.serial += 1;
        self.queue.Signal(&self.fence, self.serial)?;
        slot.pending = self.serial;
        if let (Some(m), Some(_)) = (mirror, display) {
            // A busy or occluded display may drop its copy, never pace XR.
            let _ = m.Present(0, DXGI_PRESENT_DO_NOT_WAIT);
            self.last = Instant::now();
        }
        Ok(())
    }
}

unsafe fn wait(fence: &ID3D12Fence, value: u64) -> Result<()> {
    let start = Instant::now();
    while fence.GetCompletedValue() < value {
        if start.elapsed() > Duration::from_secs(2) {
            return Err("DX12 queue stalled".into());
        }
        thread::sleep(Duration::from_millis(1));
    }
    Ok(())
}

impl Drop for Transfer {
    fn drop(&mut self) {
        // All commands referencing borrowed swapchain images must retire first.
        unsafe {
            let _ = wait(&self.fence, self.serial);
        }
    }
}
