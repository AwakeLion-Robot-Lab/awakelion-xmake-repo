package("miniawarch")
    set_kind("library", {headeronly = true})
    set_homepage("https://github.com/AwakeLion-Robot-Lab/miniAWARCH")
    set_description("Lightweight C++20 real-time robotics framework for resource-constrained Linux boards.")
    set_license("Apache-2.0")

    add_urls("https://github.com/AwakeLion-Robot-Lab/miniAWARCH/archive/refs/tags/$(version).tar.gz",
             "https://github.com/AwakeLion-Robot-Lab/miniAWARCH.git")

    add_versions("v0.0.1-alpha", "d66e457696457973b2dce3c81150ef5a825bafc0388b7bf3b1adb2ca768bc7bf")

    add_configs("web", {description = "Enable zenoh-pico remote transport wrappers.", default = true, type = "boolean"})
    add_configs("msgs", {description = "Generate and install built-in FlatBuffers message headers.", default = true, type = "boolean"})

    add_deps("eigen 5.0.1", "manif 0.0.5", "rapidyaml 0.16.0", "tinyxml2 11.0.0", "flatbuffers v25.12.19")

    on_check("cross", function (package)
        assert(not package:targetos() or package:targetos() == "linux", "miniawarch only supports Linux targets!")
    end)

    on_load(function (package)
        package:add("syslinks", "pthread", "rt", "m", "dl")
        package:add("defines", "EIGEN_DONT_PARALLELIZE")
        if package:is_debug() then
            package:add("defines", "EIGEN_RUNTIME_NO_MALLOC")
        end
        if package:config("web") then
            package:add("deps", "zenoh-pico 1.10.2")
        end
        if package:config("msgs") and package:is_cross() then
            package:add("deps", "flatbuffers v25.12.19", {host = true, private = true, alias = "flatbuffers_host"})
        end
    end)

    on_install("linux", "cross", function (package)
        os.cp("include/miniawarch", package:installdir("include"))

        if package:config("msgs") then
            import("lib.detect.find_tool")

            local fb_pkg = package:dep("flatbuffers_host") or package:dep("flatbuffers")
            assert(fb_pkg, "miniawarch: flatbuffers dependency not found")

            local fb_bin_dir = fb_pkg:installdir("bin")
            local fb_inc_dir = table.wrap(fb_pkg:get("sysincludedirs"))[1]
                or table.wrap(fb_pkg:get("includedirs"))[1]
                or fb_pkg:installdir("include")
            assert(fb_inc_dir and os.isdir(fb_inc_dir), "miniawarch: flatbuffers include directory not found")

            local flatc_tool = find_tool("flatc", {paths = {fb_bin_dir}, norun = true})
            assert(flatc_tool, "miniawarch: flatc not found in " .. tostring(fb_bin_dir))
            local flatc = flatc_tool.program

            local workdir = path.join(os.curdir(), "build_msgs")
            local msg_inc_dir = package:installdir("include", "miniawarch", "comm", "msg")
            os.mkdir(workdir)
            os.mkdir(msg_inc_dir)

            local host_cxx = find_tool("c++") or find_tool("g++") or find_tool("clang++")
            assert(host_cxx, "miniawarch: host C++ compiler not found")

            local tool_bin = path.join(workdir, "fbs_traits_gen")
            os.vrunv(host_cxx.program, {
                "-std=c++20",
                "-O2",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-isystem",
                fb_inc_dir,
                "tools/fbs_traits_gen.cpp",
                "-o",
                tool_bin,
            })

            local schema_dir = path.join(os.curdir(), "include", "miniawarch", "comm", "msg")
            local schemas = os.files(path.join(schema_dir, "*.fbs"))
            table.sort(schemas)
            for _, sourcefile in ipairs(schemas) do
                local stem = path.basename(sourcefile)
                local rel_source = path.relative(sourcefile, os.curdir()):gsub("\\", "/")
                local bfbs_file = path.join(workdir, stem .. ".bfbs")
                local traits_hdr = path.join(msg_inc_dir, stem .. "_traits.hpp")

                os.vrunv(flatc, {
                    "--cpp",
                    "--gen-object-api",
                    "--gen-name-strings",
                    "-I",
                    schema_dir,
                    "-I",
                    os.curdir(),
                    "-o",
                    msg_inc_dir,
                    sourcefile,
                })
                os.vrunv(flatc, {
                    "-b",
                    "--schema",
                    "--bfbs-filenames",
                    os.curdir(),
                    "-I",
                    schema_dir,
                    "-I",
                    os.curdir(),
                    "-o",
                    workdir,
                    sourcefile,
                })
                os.vrunv(tool_bin, {
                    "--bfbs",
                    bfbs_file,
                    "--source",
                    rel_source,
                    "--generated-header",
                    stem .. "_generated.h",
                    "--output",
                    traits_hdr,
                })
            end
        end
    end)

    on_test(function (package)
        local extra_includes = {}
        local extra_checks = {}
        if package:config("msgs") then
            table.insert(extra_includes, '#include "miniawarch/comm/msg/header_traits.hpp"')
            table.insert(extra_includes, '#include "miniawarch/comm/msg/imu_traits.hpp"')
            table.insert(extra_includes, '#include "miniawarch/comm/msg/log_traits.hpp"')
            table.insert(extra_includes, '#include "miniawarch/comm/msg/servo_traits.hpp"')
            table.insert(extra_checks, [[
                static_assert(mar::RawPODMessageCpt<mar::msg::Header>);
                static_assert(mar::RawPODMessageCpt<mar::msg::Imu>);
                static_assert(mar::RawPODMessageCpt<mar::msg::Servo>);
                static_assert(mar::comm::HasSerializerTraitsCpt<mar::msg::LogT>);
                mar::msg::Header hdr {};
                mar::msg::Imu imu {};
                mar::msg::Servo servo {};
                mar::msg::LogT log {};
                (void)hdr;
                (void)imu;
                (void)servo;
                (void)log;
            ]])
        end
        if package:config("web") then
            table.insert(extra_checks, [[
                static_assert(mar::ZenohPayloadType::RawPOD != mar::ZenohPayloadType::UTF8String);
                mar::ZenohSession::Option session_opt {};
                (void)session_opt;
            ]])
        end

        local snippet = string.format([[
            #include <array>
            #include <cstddef>
            #include "miniawarch/miniawarch.hpp"
            %s
            void test() {
                constexpr std::array<std::byte, 9U> kCheck = {
                    std::byte{'1'}, std::byte{'2'}, std::byte{'3'},
                    std::byte{'4'}, std::byte{'5'}, std::byte{'6'},
                    std::byte{'7'}, std::byte{'8'}, std::byte{'9'},
                };
                static_assert(mar::CRC32C::compute(kCheck) == 0xe3069283U);
                static_assert(mar::toString(mar::ServiceError::Timeout) == "Timeout");
                static_assert(mar::toString(mar::LifecycleState::Running) == "Running");
                static_assert(mar::toString(mar::FaultPolicy::ShutdownAll) == "ShutdownAll");
                mar::MPMCQueue<int> queue(8);
                auto cfg = mar::YAMLConfig::fromString("rate_hz: 1000\n");
                auto urdf_model = mar::urdf::Model::fromString("<robot name=\"pkg\"><link name=\"base\"/></robot>", nullptr);
                auto tf = mar::tf::Transform<double>::identity();
                auto format = mar::TCPLogFormat::JSONLine;
                mar::Logger::Ptr logger_ptr {};
                mar::UART uart;
                mar::GPIO gpio;
                mar::SPI spi;
                mar::PWM pwm;
                mar::Lifecycle lifecycle("pkg_test");
                mar::Node node("pkg_node");
                mar::Executor executor;
                (void)queue;
                (void)cfg;
                (void)urdf_model;
                (void)tf;
                (void)format;
                (void)logger_ptr;
                (void)uart;
                (void)gpio;
                (void)spi;
                (void)pwm;
                (void)lifecycle;
                (void)node;
                (void)executor;
                %s
            }
        ]], table.concat(extra_includes, "\n"), table.concat(extra_checks, "\n"))

        assert(package:check_cxxsnippets({test = snippet}, {configs = {languages = "c++20"}}))
    end)
