// Run PartdownReader.scad on one Partdown file the way MakerWorld's website delivers it (line breaks become spaces).
// node run.mjs part.txt out.stl ["parameters text"] [--keep-breaks]
import { createOpenSCAD } from "openscad-wasm-prebuilt";
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
const here = path.dirname(fileURLToPath(import.meta.url));
const [, , partFile, outFile, params = "", flag] = process.argv;
const esc = (t) => '"' + t.replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n").replace(/\t/g, "\\t") + '"';
let text = partFile === "-" ? "" : fs.readFileSync(partFile, "utf8");
if (flag !== "--keep-breaks") text = text.replace(/\r?\n/g, " ");
const src = fs.readFileSync(process.env.PD_SCAD || path.join(here, "..", "src", "PartdownReader.scad"), "utf8")
  .replace('partdown = "";', "partdown = " + esc(text) + ";").replace('parameters = "";', "parameters = " + esc(params) + ";").replace('show = "";', 'show = "part";');
const out = [];
const os = await createOpenSCAD({ print: (x) => out.push(x), printErr: (x) => out.push(x) });
const inst = os.getInstance();
inst.FS.writeFile("/in.scad", src);
// BOSL2 at the version MakerWorld runs (2.0.716, commit 9ebe0ab1): git clone https://github.com/BelfrySCAD/BOSL2 and check that commit out
const bosl = process.env.BOSL2_DIR || path.join(here, ".cache", "BOSL2");
if (/<BOSL2\//.test(src)) { inst.FS.mkdir("/BOSL2"); for (const n of fs.readdirSync(bosl)) if (n.endsWith(".scad")) inst.FS.writeFile("/BOSL2/" + n, fs.readFileSync(path.join(bosl, n))); }
// Fonts, so text is drawn here as it is on MakerWorld: the four typefaces 3D Builds letters with (Poppins Medium and Bold, Lora SemiBold, Geist
// Mono SemiBold, all on MakerWorld), and Liberation Sans in place of MakerWorld's own font for text without font: and for the error plate.
inst.FS.mkdir("/fonts"); inst.FS.writeFile("/fonts/fonts.conf", '<?xml version="1.0"?><!DOCTYPE fontconfig SYSTEM "fonts.dtd"><fontconfig><dir>/fonts</dir></fontconfig>');
const fd = process.env.PD_FONTS || path.join(here, ".cache", "fonts");
for (const n of ["LiberationSans-Bold.ttf", "LiberationSans-Regular.ttf", "Poppins-Medium.ttf", "Poppins-Bold.ttf", "Lora.ttf", "GeistMono.ttf"]) {
  const f = [path.join(fd, n.replace(/^(Lora|GeistMono)/, "$1-SemiBold")), path.join(fd, n), path.join("/usr/share/fonts/truetype/liberation", n)].find((p) => fs.existsSync(p));
  if (!f) { console.error(`The font ${n} is missing, so lettering would be left out. Run test/setup.sh to fetch it.`); process.exit(1); }
  inst.FS.writeFile("/fonts/" + n, fs.readFileSync(f));
}
const t0 = Date.now();
let rc;
try { rc = inst.callMain(["/in.scad", "-o", "/out.stl", "--backend=manifold", "--export-format=binstl", "--enable=roof"]); } catch (e) { rc = "throw " + e; }
const ms = Date.now() - t0;
for (const l of out) if (/RND|PARTDOWN|WARNING|ERROR|rror/.test(l) && !/Fontconfig|Can't get font/.test(l)) console.log(l.replace(/^ECHO: /, ""));
console.log("rc", rc, ms + " ms");
if (rc === 0 && outFile) fs.writeFileSync(outFile, inst.FS.readFile("/out.stl"));
