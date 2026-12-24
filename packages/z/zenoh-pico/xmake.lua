package("zenoh-pico")
    set_homepage("https://github.com/eclipse-zenoh/zenoh-pico")
    set_description("The C client library for Eclipse Zenoh targeting pico devices.")
    set_license("EPL-2.0 OR Apache-2.0")

    set_urls("https://github.com/eclipse-zenoh/zenoh-pico.git")

    add_versions("1.10.2", "6a881c21dad1f778d0529eb9f297bea339016526")

    add_configs("shared", {description = "Build shared library.", default = false, type = "boolean"})
    add_configs("frag_max_size", {description = "Maximum size for fragmented messages (Z_FRAG_MAX_SIZE).", default = 4194304, type = "number"})
    add_configs("batch_unicast_size", {description = "Maximum unicast batch size (Z_BATCH_UNICAST_SIZE).", default = 65535, type = "number"})
    add_configs("multithread", {description = "Enable multithread support (Z_FEATURE_MULTI_THREAD).", default = true, type = "boolean"})
    add_configs("publication", {description = "Enable publication support (Z_FEATURE_PUBLICATION).", default = true, type = "boolean"})
    add_configs("subscription", {description = "Enable subscription support (Z_FEATURE_SUBSCRIPTION).", default = true, type = "boolean"})
    add_configs("fragmentation", {description = "Enable message fragmentation (Z_FEATURE_FRAGMENTATION).", default = true, type = "boolean"})
    add_configs("auto_reconnect", {description = "Enable automatic reconnection (Z_FEATURE_AUTO_RECONNECT).", default = true, type = "boolean"})
    add_configs("unicast_peer", {description = "Enable unicast peer mode (Z_FEATURE_UNICAST_PEER).", default = true, type = "boolean"})
    add_configs("scouting", {description = "Enable UDP scouting (Z_FEATURE_SCOUTING).", default = true, type = "boolean"})
    add_configs("tcp_nodelay", {description = "Enable TCP_NODELAY (Z_FEATURE_TCP_NODELAY).", default = true, type = "boolean"})
    add_configs("encoding_values", {description = "Enable encoding values (Z_FEATURE_ENCODING_VALUES).", default = true, type = "boolean"})
    add_configs("session_check", {description = "Enable publisher/querier session check (Z_FEATURE_SESSION_CHECK).", default = true, type = "boolean"})
    add_configs("matching", {description = "Enable matching feature (Z_FEATURE_MATCHING).", default = true, type = "boolean"})
    add_configs("tls", {description = "Enable TLS links via Mbed TLS 2.x/3.x (Z_FEATURE_LINK_TLS).", default = false, type = "boolean"})

    add_deps("cmake")

    on_load(function (package)
        package:add("links", "zenohpico")

        if package:is_plat("linux") or (package:is_plat("cross") and (not package:targetos() or package:targetos() == "linux")) then
            package:add("defines", "ZENOH_LINUX")
            package:add("syslinks", "pthread", "rt")
        elseif package:is_plat("macosx") then
            package:add("defines", "ZENOH_MACOS")
            package:add("syslinks", "pthread")
        elseif package:is_plat("bsd") then
            package:add("defines", "ZENOH_BSD")
            package:add("syslinks", "pthread")
        elseif package:is_plat("windows") then
            package:add("defines", "ZENOH_WINDOWS")
            package:add("syslinks", "ws2_32", "iphlpapi")
        end

        if package:config("tls") then
            package:add("deps", "pkg-config", "mbedtls >=2.0.0 <4.0.0")
        end
    end)

    on_install("linux", "macosx", "windows", "bsd", "cross", function (package)
        local frag_max_size = assert(tonumber(package:config("frag_max_size")), "frag_max_size must be a number")
        local batch_unicast_size = assert(tonumber(package:config("batch_unicast_size")), "batch_unicast_size must be a number")

        local configs = {
            "-DBUILD_EXAMPLES=OFF",
            "-DBUILD_TESTING=OFF",
            "-DBUILD_TOOLS=OFF",
            "-DBUILD_INTEGRATION=OFF",
            "-DBUILD_FUZZERS=OFF",
            "-DPACKAGING=OFF",
            "-DCMAKE_BUILD_TYPE=" .. (package:is_debug() and "Debug" or "Release"),
            "-DBUILD_SHARED_LIBS=" .. (package:config("shared") and "ON" or "OFF"),
            "-DFRAG_MAX_SIZE=" .. string.format("%d", math.floor(frag_max_size)),
            "-DBATCH_UNICAST_SIZE=" .. string.format("%d", math.floor(batch_unicast_size)),
            "-DZ_FEATURE_MULTI_THREAD=" .. (package:config("multithread") and "1" or "0"),
            "-DZ_FEATURE_PUBLICATION=" .. (package:config("publication") and "1" or "0"),
            "-DZ_FEATURE_SUBSCRIPTION=" .. (package:config("subscription") and "1" or "0"),
            "-DZ_FEATURE_FRAGMENTATION=" .. (package:config("fragmentation") and "1" or "0"),
            "-DZ_FEATURE_AUTO_RECONNECT=" .. (package:config("auto_reconnect") and "1" or "0"),
            "-DZ_FEATURE_UNICAST_PEER=" .. (package:config("unicast_peer") and "1" or "0"),
            "-DZ_FEATURE_SCOUTING=" .. (package:config("scouting") and "1" or "0"),
            "-DZ_FEATURE_TCP_NODELAY=" .. (package:config("tcp_nodelay") and "1" or "0"),
            "-DZ_FEATURE_ENCODING_VALUES=" .. (package:config("encoding_values") and "1" or "0"),
            "-DZ_FEATURE_SESSION_CHECK=" .. (package:config("session_check") and "1" or "0"),
            "-DZ_FEATURE_MATCHING=" .. (package:config("matching") and "1" or "0"),
            "-DZ_FEATURE_LINK_TLS=" .. (package:config("tls") and "1" or "0"),
        }

        if package:is_plat("linux") or (package:is_plat("cross") and (not package:targetos() or package:targetos() == "linux")) then
            table.insert(configs, "-DZP_PLATFORM=linux")
        elseif package:is_plat("macosx") then
            table.insert(configs, "-DZP_PLATFORM=macos")
        elseif package:is_plat("bsd") then
            table.insert(configs, "-DZP_PLATFORM=bsd")
        elseif package:is_plat("windows") then
            table.insert(configs, "-DZP_PLATFORM=windows")
        end

        import("package.tools.cmake").install(package, configs)
    end)

    on_test(function (package)
        local frag_max_size = tonumber(package:config("frag_max_size")) or 0
        local frag_assert = ""
        if frag_max_size >= 4194304 then
            frag_assert = "static_assert(Z_FRAG_MAX_SIZE >= 4194304);"
        end
        assert(package:check_cxxsnippets({test = string.format([[
            #include <zenoh-pico.h>
            %s
            void test() {
                z_owned_config_t config;
                z_config_default(&config);
                zp_config_insert(z_loan_mut(config), Z_CONFIG_MODE_KEY, Z_CONFIG_MODE_CLIENT);
                (void)z_keyexpr_is_canon("demo/example", 12);
                z_publisher_options_t pub_opts;
                z_publisher_options_default(&pub_opts);
                pub_opts.priority = Z_PRIORITY_DATA;
                z_drop(z_move(config));
            }
        ]], frag_assert)}, {configs = {languages = "c++20"}}))
    end)
