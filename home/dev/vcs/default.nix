{
  pkgs,
  lib,
  ...
}: let
  identities = {
    # optional sshKey
    personal-github = {
      name = "EmmChriss";
      email = "emmchris@protonmail.com";
      sshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICgiFg4/zoFPYSmEqucqf/JDrniGYCLnvJl4QKgnWuzA";
    };
    oss-github = {
      name = "EmmChriss";
      email = "42001129+EmmChriss@users.noreply.github.com";
      sshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICgiFg4/zoFPYSmEqucqf/JDrniGYCLnvJl4QKgnWuzA";
    };
    moon42-github = {
      name = "EmmChriss";
      email = "emmchris@protonmail.com";
      sshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICgiFg4/zoFPYSmEqucqf/JDrniGYCLnvJl4QKgnWuzA";
    };
    prft-github = {
      name = "Molnár Krisztián";
      email = "krisztian.molnar@perficient.com";
    };
    prft-azure = {
      name = "Molnár Krisztián";
      email = "krisztian.molnar@perficient.com";
    };
  };

  extraAllowedSigners = [
    # optional validAfter, validBefore: YYYYMMDD
    # {
    #   principals = ["ci-bot@company.com"];
    #   key = "ssh-ed25519 AAAA... ci";
    #   validBefore = "20271231";
    # }
  ];

  withKeys = lib.filterAttrs (_: v: v ? sshKey) identities;
  keyPath = k: "~/.git/${k}.pub";

  table = lib.concatStringsSep "\n" (lib.mapAttrsToList
    (k: v: "${k}\t${v.name}\t${v.email}\t${lib.optionalString (v ? sshKey) (keyPath k)}")
    identities);

  repo-id = pkgs.writeShellApplication {
    name = "repo-id";
    runtimeInputs = with pkgs; [git jujutsu fzf gawk findutils coreutils];
    text = ''
      table=${lib.escapeShellArg table}
      menu=$'unset\t(path default)\t'$'\n'"$table"

      # --- args -------------------------------------------------------------
      recursive=; args=()
      for a in "$@"; do
        case $a in
          -r|--recursive) recursive=1 ;;
          -h|--help)
            echo "usage: repo-id [-r|--recursive] [profile|unset]"
            exit 0 ;;
          -*) echo "unknown option: $a" >&2; exit 1 ;;
          *) args+=("$a") ;;
        esac
      done
      set -- "''${args[@]}"

      # --- pick identity ----------------------------------------------------
      if [ $# -gt 0 ]; then
        line=$(awk -F'\t' -v k="$1" '$1 == k' <<<"$menu")
      else
        line=$(fzf --delimiter='\t' --with-nth=1..3 --prompt='identity> ' <<<"$menu") || true
      fi
      [ -n "$line" ] || { echo "unknown profile" >&2; exit 1; }
      IFS=$'\t' read -r profile name email key <<<"$line"

      # --- helpers ----------------------------------------------------------
      # Sets in_jj / in_git for the current dir.
      # strict=1: only count a repo if the current dir is its root.
      detect() {
        local strict=$1 here r
        here=$(pwd -P); in_jj=; in_git=
        if r=$(jj root 2>/dev/null); then
          [ -z "$strict" ] || [ "$(realpath "$r")" = "$here" ] && in_jj=1
        fi
        if r=$(git rev-parse --show-toplevel 2>/dev/null); then
          [ -z "$strict" ] || [ "$(realpath "$r")" = "$here" ] && in_git=1
        fi
        return 0
      }

      # "name<TAB>email" as jj currently resolves it (no snapshot).
      jj_ident() {
        printf '%s\t%s' "$(jj config get user.name 2>/dev/null)" \
                        "$(jj config get user.email 2>/dev/null)"
      }

      # Re-author @ to the new identity while still acting as the old one,
      # so @ stays mine() (mutable) and jj doesn't stack a fresh @ on top.
      retarget_wc() {
        local old=$1 new nn ne
        new=$(jj_ident)
        [ "$old" != "$new" ] || return 0
        IFS=$'\t' read -r nn ne <<<"$new"
        [ -n "$nn" ] && [ -n "$ne" ] || return 0
        jj --quiet metaedit --update-author --ignore-immutable -r @ \
          || echo "warning: could not re-author @ in $PWD" >&2
      }

      apply_jj() {
        local old
        old=$(jj_ident)
        if [ "$profile" = unset ]; then
          for k in user.name user.email signing.behavior signing.key; do
            jj config unset --repo "$k" 2>/dev/null || true
          done
        else
          jj config set --repo user.name  "$name"
          jj config set --repo user.email "$email"
          if [ -n "$key" ]; then
            jj config set --repo signing.behavior drop
            jj config set --repo signing.key "$key"
            jj config set --repo revsets.git-sign-on-push "~signed() & mine()"
          else
            jj config set --repo signing.behavior drop
            jj config unset --repo signing.key 2>/dev/null || true
            jj config unset --repo revsets.git-sign-on-push 2>/dev/null || true
          fi
        fi
        retarget_wc "$old"
      }

      apply_git() {
        if [ "$profile" = unset ]; then
          for k in user.name user.email user.signingKey commit.gpgSign tag.gpgSign; do
            git config --local --unset "$k" 2>/dev/null || true
          done
        else
          git config --local user.name  "$name"
          git config --local user.email "$email"
          if [ -n "$key" ]; then
            git config --local user.signingKey "$key"
            git config --local commit.gpgSign true
            git config --local tag.gpgSign true
          else
            git config --local --unset user.signingKey 2>/dev/null || true
            git config --local commit.gpgSign false
            git config --local tag.gpgSign false
          fi
        fi
      }

      apply() {
        if [ -n "$in_jj" ]; then apply_jj; fi
        if [ -n "$in_git" ]; then apply_git; fi
      }

      report() {
        local out=""
        if [ -n "$in_jj" ]; then
          out+="jj: $(jj config get user.name 2>/dev/null) <$(jj config get user.email 2>/dev/null)>  "
        fi
        if [ -n "$in_git" ]; then
          out+="git: $(git config user.name) <$(git config user.email)>"
          if [ "$(git config --bool commit.gpgSign)" = true ]; then
            out+=" (signed)"
          fi
        fi
        echo "$1: $out"
      }

      # --- run --------------------------------------------------------------
      if [ -n "$recursive" ]; then
        found=
        while IFS= read -r -d "" dir; do
          (
            cd "$dir"
            detect 1
            [ -n "$in_jj$in_git" ] || exit 0
            apply
            report "$dir"
          ) || echo "failed: $dir" >&2
          found=1
        done < <(find "$PWD" \( -name .git -o -name .jj \) -prune -o -type d \
                   \( -exec test -e '{}/.git' \; -o -exec test -d '{}/.jj' \; \) -print0)
        [ -n "$found" ] || { echo "no repos under $PWD" >&2; exit 1; }
      else
        detect ""
        [ -n "$in_jj$in_git" ] || { echo "not in a repo" >&2; exit 1; }
        apply
        report "$PWD"
      fi
    '';
  };

  signerLine = {
    principals,
    key,
    validAfter ? null,
    validBefore ? null,
  }:
    lib.concatStringsSep " " (lib.filter (s: s != "") [
      (lib.concatStringsSep "," principals)
      ''namespaces="git"''
      (lib.optionalString (validAfter != null) ''valid-after="${validAfter}"'')
      (lib.optionalString (validBefore != null) ''valid-before="${validBefore}"'')
      key
    ]);

  allowedSigners = lib.concatMapStrings (s: signerLine s + "\n") (
    lib.mapAttrsToList (_: v: {
      principals = [v.email];
      key = v.sshKey;
    })
    withKeys
    ++ extraAllowedSigners
  );
in {
  imports = [
    ./jj.nix
    ./git.nix
  ];

  home.file =
    lib.mkMerge
    [
      (lib.mapAttrs'
        (k: v: lib.nameValuePair ".git/${k}.pub" {text = v.sshKey + "\n";})
        withKeys)

      {
        ".ssh/allowed-signers".text = allowedSigners;
      }
    ];

  programs.git = {
    enable = true;
    includes = [
      {
        condition = "gitdir:~/Project/prft/abionic/";
        path = "~/.config/git/abionic.gitconfig";
      }
    ];
    settings = {
      user.useConfigOnly = true;
      gpg.format = "ssh";
      gpg.ssh.allowedSignersFile = "~/.ssh/allowed-signers";
    };
  };

  programs.jujutsu = {
    enable = true;
    settings.signing = {
      backend = "ssh";
      backends.ssh.allowed-signers = "~/.ssh/allowed-signers";
    };
  };

  home.packages = [repo-id];
}
