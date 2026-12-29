//! Update 214: macht fertige .ogg-Dateien kleiner, ohne einen Ton zu ändern (nur die Packtabellen werden neu berechnet).
//! Aufruf nach neuen Klängen: cd art/klang/oggklein && cargo run --release -- ../../../klaenge/*.ogg ../../../musikanten/*.ogg
//! Danach den Ordner target löschen.
use optivorbis::{OggToOgg, Remuxer};
use std::{env, fs, io::Cursor};

fn main() {
    let (mut vorher, mut nachher) = (0, 0);
    for f in env::args().skip(1) {
        let alt = fs::read(&f).expect(&f);
        let mut neu = Vec::new();
        OggToOgg::new_with_defaults().remux(Cursor::new(&alt), &mut neu).unwrap_or_else(|e| panic!("{f}: {e}"));
        vorher += alt.len();
        nachher += neu.len().min(alt.len());
        if neu.len() < alt.len() {
            fs::write(&f, &neu).expect(&f);
        }
    }
    println!("{vorher} -> {nachher} Bytes");
}
