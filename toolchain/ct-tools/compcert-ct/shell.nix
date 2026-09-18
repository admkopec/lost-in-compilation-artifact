with import <nixpkgs> {};

let coq = coq_8_8; in

stdenv.mkDerivation {
  name = "compcert-ct-0";
  buildInputs = with coq.ocamlPackages; [
    coq ocaml findlib (menhir.override { version = "20181113"; }) coq2html
  ];

  configurePhase = "./configure x86_64-linux";

  hardeningDisable = [ "fortify" ];
}
