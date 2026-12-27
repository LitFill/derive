{
  description = "CLI for deriving some useful functions for Koka types and structs";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # koki:inputs:start
    util-kk.url = "github:LitFill/util-kk";
    # koki:inputs:end
  };

  outputs =
    { self, nixpkgs, ... }:
    let
      version = "1.4.3";

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system} system);

      # One Koka include directory per dependency. `koki add` writes the
      # lines between the markers below and `koki remove` takes them out;
      # the compiler flags and the editor include list further down are both
      # derived from them, so they cannot drift out of step with each other.
      kokaLibsFor = pkgs: [
        # koki:libs:start
        "${
          self.inputs.util-kk.packages.${pkgs.stdenv.hostPlatform.system}.default
        }/share/koka/${pkgs.koka.version}"
        # koki:libs:end
      ];

      # `--include` flags for the compiler.
      kokaLibArgs = pkgs: builtins.concatStringsSep " " (map (d: "--include=${d}") (kokaLibsFor pkgs));

      # The same list as a `koka.json` `include_dirs` array, which is what
      # editors and the Koka language server read.
      kokaJson =
        pkgs:
        ''{"include_dirs":[${builtins.concatStringsSep "," (map (d: "\"${d}\"") (kokaLibsFor pkgs))}]}'';
      # The one derivation; packages, apps and checks all point at it, so the
      # build recipe lives in a single place.
      mkDerive =
        pkgs:
        pkgs.stdenv.mkDerivation {
          pname = "derive";
          version = version;
          src = pkgs.lib.cleanSourceWith {
            src = self;
            filter =
              path: type:
              let
                base = baseNameOf (toString path);
              in
              !(builtins.elem base [
                "result"
                "koka.json"
                ".koka"
              ]);
          };

          nativeBuildInputs = with pkgs; [
            koka
            stdenv.cc # koka shells out to a C compiler for codegen
          ];

          strictDeps = true;

          buildPhase = ''
            runHook preBuild
            substituteInPlace app/version.kk --replace '@VERSION@' '${version}'
            koka -o derive -O1 ${kokaLibArgs pkgs} app/main.kk
            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall
            install -Dm755 derive $out/bin/derive
            runHook postInstall
          '';

          meta = with pkgs.lib; {
            description = "CLI for deriving some useful functions for Koka types and structs";
            mainProgram = "derive";
            platforms = platforms.unix;
          };
        };
    in
    {

      packages = forAllSystems (
        pkgs: system:
        let
          derive = mkDerive pkgs;
        in
        {
          inherit derive;
          default = derive;
        }
      );

      apps = forAllSystems (
        pkgs: system: {
          default = {
            type = "app";
            program = "${self.packages.${system}.derive}/bin/derive";
            meta = {
              description = "CLI for deriving useful functions for Koka types and structs";
              mainProgram = "derive";
            };
          };
        }
      );

      devShells = forAllSystems (
        pkgs: system: {
          default = pkgs.mkShell {
            packages = [ pkgs.koka ];
            shellHook = "printf '%s\\n' '${kokaJson pkgs}' > \"$PWD/koka.json\"";
          };
        }
      );

      # End-to-end regression check: deriving sample.kk must reproduce
      # the checked-in sample-derived.kk byte for byte, and the result
      # must typecheck (the golden is `module sample`, so it is compiled
      # under the name the module expects).
      checks = forAllSystems (
        pkgs: system: {
          derive-sample = pkgs.runCommand "derive-sample" {
            nativeBuildInputs = [ pkgs.diffutils pkgs.koka ];
          } ''
            export HOME=$TMPDIR
            ${self.packages.${system}.derive}/bin/derive -i ${./sample.kk} -o derived.kk
            diff ${./sample-derived.kk} derived.kk
            cp derived.kk sample.kk
            koka -c --main-entry=example sample.kk
            touch $out
          '';

          derive-cli = pkgs.runCommand "derive-cli" { nativeBuildInputs = [ pkgs.diffutils pkgs.koka ]; } ''
            set -euo pipefail

            derive=${self.packages.${system}.derive}/bin/derive
            sample=${./sample.kk}
            expected=${./sample-derived.kk}

            work=$(mktemp -d)
            trap 'rm -rf "$work"' EXIT
            cd "$work"

            fail() { echo "FAIL: $*" >&2; exit 1; }
            has() { grep -qF -- "$1" "$2" || fail "$2 missing: $1"; }
            hasnt() { ! grep -qF -- "$1" "$2" || fail "$2 unexpected: $1"; }

            expect-exit() {
              want=$1
              shift
              set +e
              "$@" > last.log 2>&1
              got=$?
              set -e
              [ "$got" -eq "$want" ] || fail "exit $got != $want: $*"
            }

            # --version and --list
            [ "$($derive --version)" = "derive: v${version}" ] || fail "--version"
            [ "$($derive --list)" = "show, eq, cmp, add" ] || fail "--list"
            $derive --version > /dev/null
            $derive --list > /dev/null

            # --help documents the list flag
            $derive --help > help.txt
            has "Usage: derive [options] FILE" help.txt
            has "--list" help.txt

            # -r prints to stdout and writes nothing
            $derive -r -i "$sample" -o dry.kk > dry.out
            diff "$expected" dry.out || fail "dry-run output"
            [ ! -e dry.kk ] || fail "dry-run wrote dry.kk"

            # normal run writes the file, stdout stays empty
            $derive -i "$sample" -o out.kk > out.stdout
            [ ! -s out.stdout ] || fail "normal run printed to stdout"
            diff "$expected" out.kk || fail "normal output"

            # attached and separated spellings agree
            $derive -i"$sample" -oattached.kk
            $derive --input="$sample" --output=long.kk
            $derive -i "$sample" -o separated.kk
            for f in attached.kk long.kk separated.kk; do
              diff "$expected" "$f" || fail "$f"
            done

            # -d show keeps show only and rewrites the directive
            $derive -d show -i "$sample" -o show.kk
            hasnt "/eq" show.kk
            hasnt "/cmp" show.kk
            hasnt "/add" show.kk
            has "/show" show.kk
            has "// boolean.derive(eq, cmp, add)" show.kk

            # default parameter values, function types, and multi-line parens
            cat > defaults.kk <<'EOF'
            struct config(
              verbose : bool = False,
              name : string = ""
            )

            // config.derive(show, eq)

            type state<a>
              Empty
              Values(value : a, values : list<a> = [])
              Waiting(listener : a -> ioc (), listeners : list<a -> ioc ()> = [])

            // state.derive(show, eq)

            abstract value struct point(x : int = 0, y : int = 0)

            // point.derive(show, eq)
            EOF
            $derive -i defaults.kk -o defaults-out.kk
            has "co__derived_show.verbose" defaults-out.kk
            has "co__derived_show.name" defaults-out.kk
            has "co__derived_eq_1.verbose == co__derived_eq_2.verbose" defaults-out.kk
            has "Values(value=" defaults-out.kk
            has "Waiting(listener=" defaults-out.kk
            has "po__derived_show.x" defaults-out.kk
            has "po__derived_show.y" defaults-out.kk

            # a block the parser cannot handle is emitted verbatim, in its
            # original line order (it used to come out reversed)
            cat > unparsed.kk <<'EOF'
            module unparsed

            struct t(
              x : int,
              y : int,
            )

            // t.derive(show)
            EOF
            $derive -i unparsed.kk -o unparsed-out.kk
            has "// t.derive(show)" unparsed-out.kk
            [ "$(grep -n '^struct t($' unparsed-out.kk | cut -d: -f1)" \
              -lt "$(grep -n '^  x : int,$' unparsed-out.kk | cut -d: -f1)" ] \
              || fail "unparsed block was reordered"
            [ "$(grep -n '^  x : int,$' unparsed-out.kk | cut -d: -f1)" \
              -lt "$(grep -n '^  y : int,$' unparsed-out.kk | cut -d: -f1)" ] \
              || fail "unparsed block was reordered"
            [ "$(grep -n '^  y : int,$' unparsed-out.kk | cut -d: -f1)" \
              -lt "$(grep -n '^)$' unparsed-out.kk | cut -d: -f1)" ] \
              || fail "unparsed block was reordered"

            # `arg: ty` (no space before the colon) parses the same as `arg : ty`
            cat > nospace.kk <<'EOF'
            module nospace

            struct point(x: int, y: int)

            // point.derive(show, eq)

            type pair<a>
              Pair(x: a, y: a)

            // pair.derive(show)
            EOF
            $derive -i nospace.kk -o nospace-out.kk
            has "pub fun point/show" nospace-out.kk
            has "po__derived_show.x" nospace-out.kk
            has "pub fun pair/show" nospace-out.kk
            has "Pair(x, y)" nospace-out.kk

            # a directive that derives nothing is reported at -V and silent otherwise
            cat > mismatch.kk <<'EOF'
            module mismatch

            type t
              A
              B

            // u.derive(show)
            EOF
            $derive -i mismatch.kk -o mismatch-out.kk > mismatch.log
            [ ! -s mismatch.log ] || fail "mismatch was not silent"
            $derive -V -i mismatch.kk -o mismatch-v.kk > mismatch-v.log
            has "derives nothing" mismatch-v.log
            has "the preceding type is t" mismatch-v.log
            has "// u.derive(show)" mismatch-out.kk

            # repeated and comma-separated kinds both select show+eq+cmp+add
            $derive -d show -d eq -d cmp -d add -i "$sample" -o repeated.kk
            diff "$expected" repeated.kk || fail "repeated -d"
            $derive --derivable=show,eq,cmp,add -i "$sample" -o comma.kk
            diff "$expected" comma.kk || fail "comma -d"

            # verbosity: -V info, -V2 / -V 2 / -V=2 debug, -q silences
            $derive -V -i "$sample" -o v1.kk > v1.log
            has "[ info  ]" v1.log
            hasnt "[ debug ]" v1.log

            $derive -V2 -i "$sample" -o v2.kk > v2.log
            has "[ debug ]" v2.log
            $derive -V 2 -i "$sample" -o v2sep.kk > v2sep.log
            has "[ debug ]" v2sep.log
            $derive -V=2 -i "$sample" -o v2eq.kk > v2eq.log
            has "[ debug ]" v2eq.log

            $derive -V2 -q -i "$sample" -o quiet.kk > quiet.log
            [ ! -s quiet.log ] || fail "quiet was not quiet"

            # `--` ends flags, and --no-dry-run is accepted
            $derive -o dashdash.kk -- "$sample"
            diff "$expected" dashdash.kk || fail "-- output"
            $derive --no-dry-run -i "$sample" -o nodry.kk > nodry.log
            [ ! -s nodry.log ] || fail "--no-dry-run printed"
            diff "$expected" nodry.kk || fail "--no-dry-run output"

            # output defaults to the input file
            cp "$sample" in.kk
            chmod u+w in.kk
            $derive -i in.kk
            diff "$expected" in.kk || fail "default output"

            # errors are reported and exit nonzero
            expect-exit 1 "$derive" -d bogus -i "$sample"
            has "unknown derivable: bogus" last.log
            has "Usage: derive" last.log

            expect-exit 1 "$derive"
            has "no input file specified" last.log

            expect-exit 1 "$derive" -i "$work/no-such-file.kk"
            has "unable to read text file" last.log

            touch blocker
            expect-exit 1 "$derive" -i "$sample" -o "$work/blocker/out.kk"
            has "unable to write text file" last.log
            # regression: cross-constructor add fallback must compile
            cat > shape.kk <<'EOF'
            module shape
            pub type shape
              Rect(w : int, h : int)
              Dot
            // shape.derive(add)
            pub fun main()
              ()
            EOF
            $derive -i shape.kk -o shape-out.kk
            cp shape-out.kk shape.kk
            HOME=$TMPDIR koka -c shape.kk > shape-build.log 2>&1 || fail "shape add fallback does not compile"

            # regression: derived cmp is total on reverse constructor pairs,
            # and std generic cmp operators resolve from cmp alone
            cat > cmprun.kk <<'EOF'
            module cmprun
            pub type thing
              Alpha
              Beta(n : int)
              Gamma
            // thing.derive(cmp)
            pub fun main()
              (Gamma > Beta(3)).println
              (Alpha < Gamma).println
              ((Gamma <=> Alpha) == Gt).println
              (Beta(1) == Beta(1)).println
            EOF
            $derive -i cmprun.kk -o cmprun-out.kk
            has "_ -> Gt" cmprun-out.kk
            cp cmprun-out.kk cmprun.kk
            HOME=$TMPDIR koka -c cmprun.kk > cmprun-build.log 2>&1 || fail "cmprun does not compile"
            cmprun_out=$(.koka/v3.2.9/*/cmprun__main) || fail "cmprun crashed (cmp not total?)"
            [ "$cmprun_out" = "True
            True
            True
            True" ] || fail "cmprun output: $cmprun_out"

            # fn-typed field: cmp uses the operator form, never a bare /cmp call
            cat > fnfield.kk <<'EOF'
            module fnfield
            pub type withfn
              Mk(f : int -> string)
            // withfn.derive(cmp)
            EOF
            $derive -i fnfield.kk -o fnfield-out.kk
            has "(wi__derived_cmp_11 <=> wi__derived_cmp_21)" fnfield-out.kk
            hasnt "-> /cmp(" fnfield-out.kk
            hasnt "match /cmp(" fnfield-out.kk

            # duplicated kinds / directives generate each function once
            cat > dup.kk <<'EOF'
            module dup
            pub type tt
              Aone
              Bone
            // tt.derive(show, show)
            // tt.derive(show)
            EOF
            $derive -i dup.kk -o dup-out.kk
            [ "$(grep -c 'pub fun tt/show' dup-out.kk)" = 1 ] || fail "duplicate show generated"

            # spelling variants: double-space pub, kind tyvar, no-space directive
            cat > spell.kk <<'EOF'
            module spell
            pub  type tt<a :: V>
              Mk(x : a)
            //tt.derive(show)
            EOF
            $derive -i spell.kk -o spell-out.kk
            has "pub fun tt/show" spell-out.kk

            # extra positionals and -i plus FILE are errors
            expect-exit 1 "$derive" dup.kk spell.kk
            expect-exit 1 "$derive" -i dup.kk spell.kk

            # abbreviated long flag with separated value
            $derive --inp "$sample" -o abbrev.kk
            diff "$expected" abbrev.kk || fail "abbreviated --inp"

            # trace level exists at -V3 and the result dump moved there
            $derive -V3 -i "$sample" -o v3.kk > v3.log
            has "[ trace ]" v3.log
            hasnt "[ trace ]" v2.log

            touch $out
          '';
        }
      );
    };
}
