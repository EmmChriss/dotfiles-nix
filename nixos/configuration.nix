{
  config,
  pkgs,
  inputs,
  outputs,
  ...
}:
# Template: https://github.com/Misterio77/nix-starter-configs; standard variant
{
  # You can import other nixos modules here
  imports = [
    # if you wanto use modules your own flake exports (from modules/nixos)
    # outputs.nixosModules.example

    # Or modules from other flakes (such as nixos-hardware):
    # inputs.hardware.nixosModules.common-cpu-am
    # inputs.hardware.nixosModules.common-ssd

    # import entire laptop config
    inputs.nixos-hardware.nixosModules.lenovo-ideapad-15arh05

    # enable amd-pstate
    inputs.nixos-hardware.nixosModules.common-cpu-amd-pstate

    # Import your generated (nixos-generate-config) hardware configuration
    ./hardware-configuration.nix

    # Deduplicate files system-wide
    outputs.nixosModules.duperemove

    # Configure ProtonVPN
    ./protonvpn.nix

    # Configure Gaming specialization
    ./gaming.nix
  ];

  # remove unnecessary preinstalled packages
  environment.defaultPackages = [];

  # Nix settings
  nix = {
    settings = {
      auto-optimise-store = true;
      trusted-users = ["morga"];
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };
    gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 7d";
    };
  };

  # Boot
  boot = {
    tmp.cleanOnBoot = true;
    loader = {
      timeout = 1;
      efi = {
        canTouchEfiVariables = false;
        efiSysMountPoint = "/boot/efi";
      };
      grub = {
        memtest86.enable = true;
        efiSupport = true;
        device = "nodev";
      };
    };
  };

  # Networking
  networking.hostName = "morga";
  networking = {
    # enable NetworkManager
    networkmanager = {
      enable = true;
      wifi.powersave = true;

      dns = "systemd-resolved";
      connectionConfig = {
        "ipv4.ignore-auto-dns" = true;
        "ipv6.ignore-auto-dns" = true;
      };
    };

    useDHCP = false;
    dhcpcd.enable = false;
    nameservers = [
      "9.9.9.9#dns.quad9.net"
      "1.1.1.1#cloudflare-dns.com"
      "8.8.8.8"
      "8.8.4.4"
    ];
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSOverTLS = true;
      DNSSEC = true;
      Domains = ["~."];
      FallbackDNS = [];
    };
  };

  # Locale
  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "us";
  };

  # Enable touchpad support
  services.libinput.enable = true;

  # Hardware
  hardware = {
    enableRedistributableFirmware = true;

    bluetooth = {
      enable = true;

      # enables fetchin bluetooth headset battery status
      settings.General = {
        FastConnectable = true;
        Experimental = true;
      };
    };
  };

  environment.systemPackages =
    [
      pkgs.wireguard-tools

      # Power monitor with system access
      # NOTE: powertop can be started as a service, but it messes with my wireless
      # mouse, and I didn't look into how to disable just that
      # powerManagement.powertop.enable = true;
      pkgs.powertop

      # adb and others
      pkgs.android-tools
    ]
    ++ (with pkgs; [
      # support both 32- and 64-bit applications
      wineWow64Packages.stable

      # native wayland support (unstable)
      wineWow64Packages.waylandFull
    ]);

  # Audio
  # see NixOS Wiki:Audio
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;

    wireplumber.extraConfig.bluetooth-enhancements = {
      "monitor.bluez.properties" = {
        "bluez5.enable-hw-volume" = true;
        "bluez5.enable-sbc-xq" = true;
        "bluez5.enable-msbc" = true;
      };
      "wireplumber.settings" = {
        # do not switch to headset profile ever
        "bluetooth.autoswitch-to-headset-profile" = false;
      };
    };
  };

  # Sudo
  security.sudo = {
    enable = true;
    wheelNeedsPassword = false;
    extraConfig = ''
      Defaults env_keep += "http_proxy https_proxy"
      Defaults env_keep += "HTTP_PROXY HTTPS_PROXY"
      Defaults env_keep += "ftp_proxy FTP_PROXY"
      Defaults env_keep += "EDITOR VISUAL"
    '';
  };
  security.protectKernelImage = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.morga = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "docker"
      "podman"
      "adbusers"
    ];
  };

  # Instead of setting as login shell, run fish immediately when bash starts
  # Also switch to fish on first nix-shell
  # See: https://nixos.wiki/wiki/Fish
  programs.fish.enable = true;
  programs.bash.interactiveShellInit = ''
    if [[ $(${pkgs.procps}/bin/ps --no-header --pid=$PPID --format=comm) != "fish" && -z ''${BASH_EXECUTION_STRING} ]]
    then
      shopt -q login_shell && LOGIN_OPTION='--login' || LOGIN_OPTION=""
      exec ${pkgs.fish}/bin/fish $LOGIN_OPTION
    fi
  '';

  # Display manager
  services.displayManager.gdm.enable = true;

  # Window manager
  # NOTE: hyprland is installed here, but configured in home-manager
  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true;
  };

  # symlink to current hyprland's lua stubs
  environment.etc."hl.meta.lua".source = "${pkgs.hyprland}/share/hypr/stubs/hl.meta.lua";

  hardware.graphics.enable = true;

  # Nvidia
  hardware.nvidia = {
    open = true;

    # creates specialization called "battery-saver"
    primeBatterySaverSpecialisation = true;

    # modesetting is usually needed
    modesetting.enable = true;
    nvidiaPersistenced = true;
    nvidiaSettings = false;
    powerManagement = {
      enable = true;
      finegrained = true;
    };
    prime = {
      reverseSync.enable = true;
      sync.enable = false;
    };
  };

  # power saving
  services.power-profiles-daemon.enable = false;
  services.auto-cpufreq = {
    enable = true;
    settings = {
      battery = {
        governor = "powersave";
        turbo = "never";
      };
      charger = {
        governor = "performance";
        turbo = "auto";
      };
    };
  };

  boot.kernel.sysctl = {
    # according to Arch Wiki, Pop OS uses these settings with zram
    # https://wiki.archlinux.org/title/Zram
    # 100, not 180: zswap writes back to disk, so swap isn't cheaper than file IO
    "vm.swappiness" = 100;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.page-cluster" = 0;

    # increase various system limits
    "fs.inotify.max_user_watches" = 10485760;
    "fs.aio-max-nr" = 10485760;
    "fs.file-max" = 10485760;
  };

  # acpi_call: rapid charge toggle (`ideapad-rc`); ideapad_laptop has no
  # rapid-charge support, only conservation mode (charge_types Long_Life)
  boot.extraModulePackages = [config.boot.kernelPackages.acpi_call];
  boot.kernelModules = ["acpi_call"];

  boot.kernelParams = [
    # zswap: compressed RAM cache in front of disk swap
    "zswap.enabled=1"
    "zswap.compressor=zstd"
    "zswap.max_pool_percent=50"
    "zswap.shrinker_enabled=0"
  ];

  # one small-ish static swapfile
  swapDevices = [
    {
      device = "/swap";
      size = 4 * 1024;
      options = ["discard"];
    }
  ];

  # enable automatic swap file creation and management on disk
  services.swapspace.enable = true;

  # suspend on lid switch only on battery
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchDocked = "ignore";
    HandleLidSwitchExternalPower = "ignore";
  };

  # keep the desktop resident under memory pressure;
  # memory.low only applies if every ancestor cgroup grants it too
  systemd.slices.user.sliceConfig.MemoryLow = "1G";
  systemd.slices."user-".sliceConfig.MemoryLow = "1G";
  systemd.services."user@".serviceConfig.MemoryLow = "1G";
  systemd.user.slices.session.sliceConfig.MemoryLow = "512M";
  # only for app.slice children that claim it
  systemd.user.slices.app.sliceConfig.MemoryLow = "256M";

  # deduplicate files system-wide
  services.duperemove = {
    enable = true;
    hashfile = "/var/lib/duperemove.db";
    paths = ["/home"];
    extraArgs = "-dr";
    systemdInterval = "weekly";
  };

  # enable docker (podman) for dev
  virtualisation.podman = {
    enable = true;
    defaultNetwork.settings.dns_enabled = true;
    autoPrune = {
      enable = true;
      flags = ["--all"];
    };

    dockerCompat = true;
    dockerSocket.enable = true;
  };
  # virtualisation.docker.enable = true;

  # enable nix-ld
  programs.nix-ld.enable = true;

  services.dbus.implementation = "broker";

  services.udisks2 = {
    enable = true;
    settings."udisks.conf".defaults = {
      "defaults" = "noatime";
      "ntfs:ntfs3_defaults" = "uid=$UID,gid=$GID";
      "ntfs:ntfs3_allow" = "uid=$UID,gid=$GID,umask,dmask,fmask,iocharset,discard,nodiscard,sparse,nosparse,hidden,nohidden,sys_immutable,showmeta,noshowmeta,prealloc,noprealloc,hide_dot_files,nohide_dot_files,windows_names,nocase,case";
    };
  };

  qt = {
    enable = true;
    style = "adwaita-dark";
    platformTheme = "gnome";
  };

  # DO NOT CHANGE
  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "24.11";
}
