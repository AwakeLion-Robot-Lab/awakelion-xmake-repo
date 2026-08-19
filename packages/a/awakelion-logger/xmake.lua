package("awakelion-logger")
    set_kind("library", {headeronly = true})
    set_homepage("https://github.com/AwakeLion-Robot-Lab/awakelion-logger")
    set_description("A low-latency, high-throughput and few-dependencies logger for `AwakeLion Robot Lab` project.")
    set_license("Apache-2.0")

    add_deps("ixwebsocket v11.4.6")

    add_urls("https://github.com/AwakeLion-Robot-Lab/awakelion-logger.git")

    add_versions("1.2.0", "9ccd5232510baf2f558c20a18d3709be60090926")
    add_versions("1.1.0", "79386302c6e443a6c64160339136153fb88196ad")
    add_versions("1.0.2", "bde6e96539dc58b324c0699dd545e63eb43cf049")
    add_versions("1.0.1", "2d10e1273e0c73ec618a579807c74ea7f61a08ca")
    add_versions("1.0.0", "3bf0268e5fe2bb97faae850c00fad8667fa0b7c2")

    on_install(function (package)
        local configs = {}
        if package:config("shared") then
            configs.kind = "shared"
        end
        import("package.tools.xmake").install(package, configs)
    end)

    on_test(function (package)
        assert(package:check_cxxsnippets({test = [[
            #include "aw_logger/aw_logger.hpp"
            void test() {
                auto logger = aw_logger::getLogger("test");
                if(logger != nullptr)
                    AW_LOG_NOTICE(logger, "hello, awakelion-logger!");
            }
        ]]}, {configs = {languages = "c++20"}}))
    end)
