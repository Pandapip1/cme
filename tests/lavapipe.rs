use std::panic::{AssertUnwindSafe, catch_unwind};

use stardust_xr_cme::get_phys_dev_node_id;
use vulkano::{
    VulkanLibrary,
    device::physical::PhysicalDeviceType,
    instance::{Instance, InstanceCreateInfo},
};

#[test]
fn cpu_adapter_without_a_render_node_is_handled() {
    let library = VulkanLibrary::new().expect("load the Vulkan loader");
    let instance = Instance::new(library, InstanceCreateInfo::default())
        .expect("create a Vulkan instance");
    let physical_device = instance
        .enumerate_physical_devices()
        .expect("enumerate physical devices")
        .find(|device| device.properties().device_type == PhysicalDeviceType::Cpu)
        .expect("lavapipe CPU physical device");
    let properties = physical_device.properties();

    assert_eq!(
        properties.render_major, None,
        "lavapipe must not report a DRM render major number"
    );
    assert_eq!(
        properties.render_minor, None,
        "lavapipe must not report a DRM render minor number"
    );

    let node_id = catch_unwind(AssertUnwindSafe(|| get_phys_dev_node_id(&physical_device)));
    assert!(
        node_id.is_ok(),
        "a physical device without a DRM render node must not panic"
    );
}
