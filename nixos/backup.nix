{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.backup;
  dumpDir = "/var/backup/homelab";
  dump = database: ''
    ${lib.getExe' pkgs.util-linux "runuser"} -u postgres -- ${lib.getExe' config.services.postgresql.package "pg_dump"} -Fc -Z0 ${database} > ${dumpDir}/${database}.dump
  '';
in
{
  options.homelab.backup = {
    enable = lib.mkEnableOption "nightly encrypted backups";
    repository = lib.mkOption { type = lib.types.str; };
    rcloneConfigFile = lib.mkOption { type = lib.types.path; };
    passwordFile = lib.mkOption { type = lib.types.path; };
    paths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
    };
    databases = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
    };
  };

  config = lib.mkIf (cfg.enable && cfg.paths != [ ]) {
    systemd.tmpfiles.rules = [ "d ${dumpDir} 0700 root root -" ];

    services.restic.backups.homelab = {
      inherit (cfg) passwordFile repository rcloneConfigFile;
      initialize = true;
      paths = cfg.paths ++ lib.optional (cfg.databases != [ ]) dumpDir;
      exclude = [
        "**/*.log"
        "**/*.log.*"
        "**/tts"
      ];
      backupPrepareCommand = lib.concatMapStrings dump cfg.databases;
      timerConfig = {
        OnCalendar = "*-*-* 21:30:00";
        RandomizedDelaySec = "15m";
        Persistent = true;
      };
      pruneOpts = [ "--keep-daily 7" ];
    };
  };
}
