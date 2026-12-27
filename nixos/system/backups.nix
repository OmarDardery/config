# The home folder, every day, to /mnt/storage/backup. Keeps 7 days, 4 weeks, 6 months.
# Get files back:  sudo restic-home snapshots
#                  sudo restic-home restore latest --target /tmp/restored
# The password is made on this machine and stays in /var/lib/restic/home.password.
# Without it the backups cannot be read: keep a copy somewhere else.
{ lib, pkgs, ... }:
let
  password = "/var/lib/restic/home.password";
in
{
  services.restic.backups.home = {
    repository = "/mnt/storage/backup";
    passwordFile = password;
    paths = [ "/home/oad" ];
    initialize = true;
    runCheck = true;
    extraBackupArgs = [
      "--one-file-system"
      "--exclude-caches"
    ];
    # Things that can be downloaded again.
    exclude =
      map (path: "/home/oad/${path}") [
        ".cache"
        ".cargo/git"
        ".cargo/registry"
        ".local/share/Trash"
        ".local/share/flatpak"
        ".local/share/Steam/steamapps/common"
        ".local/share/Steam/steamapps/downloading"
        ".local/share/Steam/steamapps/shadercache"
        ".local/share/Steam/steamapps/temp"
      ]
      ++ map (name: "**/${name}") [
        "node_modules"
        ".venv"
        ".direnv"
        "__pycache__"
      ];
    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "1h";
    };
  };

  systemd.services.restic-backups-home = {
    # Only when the disk is really there, or the backup would fill this one.
    unitConfig = {
      RequiresMountsFor = [ "/mnt/storage" ];
      ConditionPathIsMountPoint = "/mnt/storage";
    };
    wants = lib.mkForce [ ];
    after = lib.mkForce [ ];
    preStart = lib.mkBefore ''
      [[ -s ${password} ]] || (umask 077 && ${pkgs.openssl}/bin/openssl rand -base64 48 > ${password})
    '';
    serviceConfig = {
      StateDirectory = "restic";
      StateDirectoryMode = "0700";
      Nice = 19;
      IOSchedulingClass = "idle";
    };
  };
}
