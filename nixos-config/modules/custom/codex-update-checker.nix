{pkgs, ...}: let
  flakePath = "/home/lux/nixos-config";
  codex-update-script = pkgs.writeShellScript "codex-update-checker" ''
    set -euo pipefail

    FLAKE_PATH="${flakePath}"
    LOCK_FILE="$FLAKE_PATH/flake.lock"

    # Get hash before update
    OLD_HASH=$(${pkgs.coreutils}/bin/sha256sum "$LOCK_FILE" | ${pkgs.coreutils}/bin/cut -d' ' -f1)

    # Run flake update for claude-code
    cd "$FLAKE_PATH"
    ${pkgs.nix}/bin/nix flake update codex-cli 2>&1 || {
      ${pkgs.libnotify}/bin/notify-send -u critical "Codex CLI Update" "Failed to check for updates"
      exit 1
    }

    # Get hash after update
    NEW_HASH=$(${pkgs.coreutils}/bin/sha256sum "$LOCK_FILE" | ${pkgs.coreutils}/bin/cut -d' ' -f1)

    # Compare and notify
    if [ "$OLD_HASH" != "$NEW_HASH" ]; then
      ${pkgs.libnotify}/bin/notify-send -u normal "Codex CLI Update" "New version available! Run 'just nhleptupnow' to apply."
    fi
  '';
in {
  systemd.user.services.codex-update-checker = {
    Unit = {
      Description = "Checks for Codex CLI flake updates";
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${codex-update-script}";
    };
  };

  systemd.user.timers.codex-update-checker = {
    Unit = {
      Description = "Runs Codex CLI update checker hourly";
    };
    Timer = {
      OnCalendar = "hourly";
      Persistent = true;
      RandomizedDelaySec = "5min";
    };
    Install = {
      WantedBy = ["timers.target"];
    };
  };
}
