package("rapidyaml")
    set_homepage("https://github.com/biojppm/rapidyaml")
    set_description("Rapid YAML parsing and emitting")
    set_license("MIT")

    set_urls("https://github.com/biojppm/rapidyaml.git")

    add_versions("0.16.0", "f8ac8dd50f4f7916579d55a05ebf9c6488e52670")
    add_versions("0.15.2", "85bfe56e32b1cfe715aa1c39885b1b10761e7482")
    add_versions("0.15.1", "dd2e66011a5a6090cb308829e8ebc6be6bdedd11")
    add_versions("0.15.0", "e80ab40670a16fd70a3972cb77e59f280670f581")
    add_versions("0.14.0", "11fa21d3fd3ca4a65df2c0e8b59fa0cc3b5c1642")
    add_versions("0.13.0", "9f930c50c98bc1e233d297accb76b25359b27780")
    add_versions("0.12.1", "b56567b0bd24e9ce7beb08d6950a5732f62f6e74")
    add_versions("0.12.0", "b52185ecb0fff715e92dfaf8a2734a74ae004171")
    add_versions("0.11.1", "119b6042064d3828819e428e32e5a0f3035d5643")
    add_versions("0.11.0", "fc1ed83c1c771fcd5ecf8664955a48419b04a598")
    add_versions("0.10.0", "653eac9741c7728f2a87435b981737894149e002")

    add_configs("tab_tokens", {description = "Enable parsing of tabs after ':' and '-'. This is costly and disabled by default.", default = false, type = "boolean"})
    add_configs("exceptions", {description = "Throw exceptions instead of calling abort in the default error handler.", default = false, type = "boolean"})
    add_configs("shared", {description = "Build shared library.", default = false, type = "boolean"})

    add_deps("cmake")

    on_install(function (package)
        local configs = {
            "-DRYML_BUILD_TOOLS=OFF",     
            "-DRYML_BUILD_API=OFF",        
            "-DRYML_BUILD_TESTS=OFF",      
            "-DRYML_BUILD_BENCHMARKS=OFF", 
            "-DRYML_INSTALL=ON"            
        }

        table.insert(configs, "-DCMAKE_BUILD_TYPE=" .. (package:is_debug() and "Debug" or "Release"))
        table.insert(configs, "-DBUILD_SHARED_LIBS=" .. (package:config("shared") and "ON" or "OFF"))

        if package:config("tab_tokens") then
            table.insert(configs, "-DRYML_WITH_TAB_TOKENS=ON")
        end

        if package:config("exceptions") then
            table.insert(configs, "-DRYML_DEFAULT_CALLBACK_USES_EXCEPTIONS=ON")
        else
            table.insert(configs, "-DRYML_DEFAULT_CALLBACK_USES_EXCEPTIONS=OFF")
        end

        if package:config("shared") and package:is_plat("windows") then
            table.insert(configs, "-DCMAKE_WINDOWS_EXPORT_ALL_SYMBOLS=ON")
        end

        import("package.tools.cmake").install(package, configs)
    end)

    on_test(function (package)
        assert(package:check_cxxsnippets({test = [[
            #include <ryml.hpp>
            #include <c4/yml/std/string.hpp>
            void test() {
                const char* yaml = "{foo: 1}";
                ryml::Tree tree = ryml::parse_in_arena(ryml::to_csubstr(yaml));
            }
        ]]}, {configs = {languages = "c++11"}}))
    end)