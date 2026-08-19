package("awakelion-viewer")
    set_kind("library")
    set_homepage("https://github.com/AwakeLion-Robot-Lab/awakelion-viewer")
    set_description("Viewer for logger, topic monitor and so on. ")
    set_license("Apache-2.0")

    add_deps("ixwebsocket v11.4.6")

    add_urls("https://github.com/AwakeLion-Robot-Lab/awakelion-viewer.git")

    add_versions("1.0.1", "569117fbedac710ee977030d93bdf5b3669e9ff4")
    add_versions("1.0.0", "3310e1fe2a100d9f82a4276b25058f949f939da9")


    on_install(function (package)
        local configs = {}
        if package:config("shared") then
            configs.kind = "shared"
        end
        import("package.tools.xmake").install(package, configs)
    end)
