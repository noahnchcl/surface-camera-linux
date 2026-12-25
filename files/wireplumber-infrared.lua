-- Keep the infrared camera, which is for face recognition only, out of video apps (WirePlumber 0.4)
table.insert(v4l2_monitor.rules, {
  matches = { { { "device.product.name", "equals", "Surface Infrared Camera" } },
              { { "api.v4l2.path", "equals", "/dev/video52" } } },
  apply_properties = { ["device.disabled"] = true, ["node.disabled"] = true },
})
