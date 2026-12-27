// Partdown reader for MakerWorld's Parametric Model Maker.
// Paste one Partdown part (the text language of Claude's 3D Builds) and it is read and drawn here, in OpenSCAD.
// Handles a subset: see README.md. Line breaks may arrive as spaces.
// (c) 2026 Chris Auld (Cauldnz). Licence: CC BY 4.0. Source: https://github.com/cauldnz/partdown-to-scad

use <BOSL2/std.scad>
use <BOSL2/threading.scad>

/* [Your part] */
// Paste your part here. Copy all of it from Claude
partdown = "";
// Optional. Change parameters without editing the text, for example: width = 60 mm, holes = 6
parameters = "";

/* [Drawing] */
// Rounded and beveled edges. Smooth is best. Try Steps only if a part fails to draw
rims = "smooth"; // [smooth:Smooth, steps:Steps]
// Step size in mm, only used with Steps
rim_step = 0.2; // [0.1:0.05:0.5]
// Flat sides on a full circle
circle_sides = 128; // [48:16:256]

/* [Hidden] */
READER_VERSION = "1.0.2";   // the same number as the top of CHANGELOG.md; see Releases in CONTRIBUTING.md
THREAD_TURN = undef;   // where a full-length thread starts, in turns; any value is a good thread (only the tests set it)
// what BOSL2's own shapes expect to find set (its std.scad sets these only when it is included, and we only 'use' it)
$transform = [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1]]; $tags = undef; $tag = ""; $save_tag = undef; $tag_prefix = ""; $overlap = 0; $color = "default"; $save_color = undef; $anchor_override = undef; $attach_to = undef; $attach_anchor = [[0, 0, 0], [0, 0, 0], [0, 0, 1], 0]; $attach_alignment = undef; $parent_anchor = [0, 0, -1]; $parent_spin = 0; $parent_orient = [0, 0, 1]; $parent_size = undef; $parent_geom = undef; $parent_parts = undef; $attach_inside = false; $edge_angle = undef; $edge_length = undef; $tags_shown = "ALL"; $tags_hidden = []; $ghost_this = false; $ghost = false; $ghosting = false; $highlight_this = false; $highlight = false;
typed = [];   // a customiser puts the words that people type here: [the words in the part, the words typed, how wide they may be or 0]
show = "";
SAMPLE = "partdown 3 part \"Shelf bracket\" { material \"PETG\" color \"#d97757\" param width = 40 mm in 20..80 mm \"Width\" param depth = 60 mm in 40..120 mm \"Depth of the foot\" param height = 50 mm in 40..100 mm \"Height of the wall\" param thick = 5 mm in 3..8 mm \"Thickness\" param screw_d = 4.5 mm in 3..6 mm \"Screw holes\" sketch foot_plan on xy { outline = rect(width, depth, center: [0, -depth / 2], corner: [6 mm, 6 mm, 0, 0]) } foot = extrude(foot_plan, thick) sketch wall_plan on xz { outline = rect(width, height, center: [0, height / 2], corner: [0, 0, 6 mm, 6 mm]) } wall = extrude(wall_plan, thick) foot_screws = hole(foot.top, at: row(from: [-width / 4, -depth * 0.7], to: [width / 4, -depth * 0.7], count: 2), d: screw_d, countersink_d: 2 * screw_d) wall_screw = hole(wall.front, at: [0, height * 0.7], d: screw_d) foot_rim = chamfer(edges(foot.top, foot.sides), 1 mm) }";
// Text copied from a web page or a chat app brings odd spaces and curly quotes; make them plain before reading.
function plain_ch(o) = (o == 160 || o == 9 || o == 5760 || (o >= 8192 && o <= 8203) || o == 8239 || o == 8287 || o == 12288 || o == 65279) ? 32
  : (o == 8220 || o == 8221) ? 34 : (o == 8216 || o == 8217) ? 39 : (o == 8722 || o == 8211) ? 45 : o;
function plain(s) = [for (c = s) let(o = ord(c)) o > 31 && o < 127 ? o : plain_ch(o)];   // from here on text is a list of character codes: s[i] has to count from the start of a string every time
// "Copy all of it" can bring a little chat text along. Keep from the word partdown (or part "...") to the brace that
// closes the part, and drop anything before or after.
function find_at(s, pat) = let(k = [for (c = pat) ord(c)], n = len(k), h = [for (i = [0 : 1 : len(s) - n]) if (s[i] == k[0] && s[i + 1] == k[1] && len([for (j = [2 : n - 1]) if (s[i + j] != k[j]) 1]) == 0) i]) len(h) == 0 ? -1 : h[0];
function close_at(s, st) = let(B = [for (i = [st : 1 : len(s) - 1]) if (s[i] == 123 || s[i] == 125) i], m = len(B),
    e = [for (k = 0, d = 0, c = m > 0 ? s[B[0]] : 0; k < m && d >= 0; d = c == 123 ? d + 1 : d <= 1 ? -1 : d - 1, k = k + 1, c = k < m ? s[B[k]] : 0) if (c == 125 && d <= 1) B[k]]) len(e) == 0 ? len(s) - 1 : e[0];
function trim_part(s) = let(a = find_at(s, "partdown "), b = find_at(s, "part \""), st = a >= 0 && (b < 0 || a < b) ? a : b)
  st < 0 ? s : let(en = close_at(s, st)) [for (i = [st : en]) s[i]];

SHAPES_OK = ["rect", "circle", "slot", "polygon", "ngon", "ellipse", "path", "stroke", "move", "turn", "mirror", "offset", "round", "repeat", "spin", "text", "gear"];
SHKEYS = [["gear", ["module", "pressure_angle", "backlash", "turn", "shift", "inside", "center", "arcs"]], ["rect", ["center", "corner", "turn"]], ["circle", ["d", "r", "center"]], ["slot", ["from", "to", "width", "end_width"]], ["polygon", ["corner"]], ["ngon", ["across", "d", "r", "center", "turn"]],
  ["ellipse", ["center", "turn"]], ["path", []], ["stroke", ["width"]], ["move", ["by"]], ["turn", []], ["mirror", ["across", "at"]], ["offset", []], ["round", []], ["repeat", ["at"]], ["spin", ["count", "step"]], ["text", ["height", "font", "at", "align", "stroke", "italic", "fit"]]];
EDGEMAX = 1200;   // above this the exact outline takes too long
SHARP = 0.2588;   // sine of 15 degrees: a smaller turn is part of a curve

// ---------------------------------------------------------------- characters
C = concat(trim_part(plain(len(partdown) < 8 ? SAMPLE : partdown)), [32, 64, 32], plain(parameters), [32]);
N = len(C);
function is_d(c) = is_num(c) && c >= 48 && c <= 57;
function is_a(c) = is_num(c) && ((c >= 97 && c <= 122) || (c >= 65 && c <= 90) || c == 95);
function sw(i, s) = C[i] != ord(s[0]) ? false : let(k = [for (c = s) ord(c)]) len([for (j = [0 : len(k) - 1]) if (C[i + j] != k[j]) 1]) == 0;
function wend(i) = (i < N && (is_a(C[i]) || is_d(C[i]))) ? wend(i + 1) : i;
function sksp(i) = (i < N && C[i] == 32) ? sksp(i + 1) : i;
// does a statement start at i? Used to find where a comment ends when the line breaks are gone
function ss(i) = let(c = C[i])
  c == 125 ? true
  : sw(i, "param ") ? (let(j = sksp(wend(i + 6))) C[j] == 58 || C[j] == 61)
  : sw(i, "let ") ? C[sksp(wend(i + 4))] == 61
  : sw(i, "sketch ") ? sw(sksp(wend(i + 7)), "on ")
  : sw(i, "frame ") ? C[sksp(wend(i + 6))] == 61
  : (sw(i, "material \"") || sw(i, "color \"") || sw(i, "made by ") || sw(i, "or made by ") || sw(i, "bought ") || sw(i, "designation \"")
     || sw(i, "warning \"") || sw(i, "mass ") || sw(i, "check ") || sw(i, "keep ") || sw(i, "part \"")) ? true
  : (is_a(c) && wend(i) > i) ? (let(j = sksp(wend(i)), k = sksp(j + 1), e = wend(k), c2 = C[sksp(e)])
      C[j] == 61 && C[j + 1] != 61 && is_a(C[k]) && e > k && (c2 == 40 || c2 == 43 || c2 == 45 || c2 == 38 || c2 == 46 || c2 == 125))
  : false;
// one step of the comment remover: [next index, mode, character out]. Modes: 0 code, 1 string, 2 comment, 3 switched-off line
function nx(st) = let(i = st[0], m = st[1], c = C[i])
  m == 1 ? [i + 1, c == 34 ? 0 : 1, c]
  : m == 0 ? (c == 34 ? [i + 1, 1, c]
      : (c == 47 && C[i + 1] == 47) ? [i + 1, sw(i, "//off") ? 3 : 2, 32]
      : [i + 1, 0, (c == 10 || c == 13 || c == 9) ? 32 : c])
  : (c == 10 || c == 13) ? [i + 1, 0, 32]
  : (i > 0 && C[i - 1] == 32 && !(c == 47 && C[i + 1] == 47) && ss(i)) ? (m == 3 ? [i + 1, 2, 32] : nx([i, 0, 0]))
  : [i + 1, m, 32];
D = [for (st = nx([0, 0, 0]); st[0] <= N; st = nx(st)) st[2]];
COMMENTS = len([for (i = [0 : N - 2]) if (C[i] == 47 && C[i + 1] == 47) 1]);
BREAKS = len([for (c = C) if (c == 10 || c == 13) 1]);

// ---------------------------------------------------------------- tokens: [kind, value], kind 0 number, 1 name, 2 string, 3 sign
K = concat([for (c = D) c < 48 ? 0 : c < 58 ? 1 : c < 65 ? 0 : c < 91 || c == 95 ? 2 : c > 96 && c < 123 ? 2 : 0], [0, 0]);   // 1 digit, 2 letter
function dend(i) = K[i] == 1 ? dend(i + 1) : i;
function numend(i) = let(j = dend(i)) (D[j] == 46 && K[j + 1] == 1) ? dend(j + 1) : j;
function wendD(i) = K[i] > 0 ? wendD(i + 1) : i;
function strend(i) = i >= N ? i : D[i] == 34 ? i : strend(i + 1);
function tskip(i) = D[i] == 32 ? tskip(i + 1) : i;
function isnum0(i) = K[i] == 1 || (D[i] == 46 && K[i + 1] == 1);
function tend(i) = let(c = D[i])
  K[i] == 2 ? wendD(i + 1) : isnum0(i) ? numend(i) : c == 34 ? strend(i + 1) + 1
  : (c == 46 && D[i + 1] == 46) ? i + 2 : ((c == 61 || c == 62 || c == 60 || c == 33) && D[i + 1] == 61) ? i + 2 : i + 1;
function ipart(i, e, acc = 0) = i >= e ? acc : ipart(i + 1, e, acc * 10 + D[i] - 48);
function num(i, j) = let(p = [for (k = [i : j - 1]) if (D[k] == 46) k][0], e = is_undef(p) ? j : p)
  ipart(i, e) + (is_undef(p) ? 0 : ipart(p + 1, j) / pow(10, j - p - 1));
function sub(i, j) = j <= i ? "" : chr([for (k = [i : j - 1]) D[k]]);
function tok(i, j) = K[i] == 2 ? [1, sub(i, j)] : isnum0(i) ? [0, num(i, j)] : D[i] == 34 ? [2, sub(i + 1, j - 1)] : [3, sub(i, j)];
T = [for (i = tskip(0), e = tend(i); i < N; i = tskip(e), e = tend(i)) tok(i, e)];
NT = len(T);
function isP(p, s) = p >= 0 && p < NT && T[p][0] == 3 && T[p][1] == s;
function isI(p, s) = p >= 0 && p < NT && T[p][0] == 1 && T[p][1] == s;
function unit(s) = s == "mm" ? 1 : s == "cm" ? 10 : s == "m" ? 1000 : s == "inch" ? 25.4 : s == "ft" ? 304.8
  : s == "deg" ? 1 : s == "rad" ? 180 / PI : s == "rev" ? 360 : undef;

// ---------------------------------------------------------------- expressions -> trees
// ["n", number] ["s", string] ["i", name] ["l", [trees]] ["c", name, items] ["d", tree, name] ["m", tree, name, items]
// ["x", tree, tree] ["b", sign, tree, tree] ["neg", tree].  An item is ["p", tree] or ["k", key, tree].
function prim(p) =
  p >= NT ? [["e"], p + 1]
  : T[p][0] == 0 ? (let(u = (p + 1 < NT && T[p + 1][0] == 1) ? unit(T[p + 1][1]) : undef, isu = !is_undef(u) && !isP(p + 2, "="))
      [["n", T[p][1] * (isu ? u : 1)], p + (isu ? 2 : 1)])
  : T[p][0] == 2 ? [["s", T[p][1]], p + 1]
  : isP(p, "(") ? (let(r = expr(p + 1)) [r[0], r[1] + 1])
  : isP(p, "[") ? (let(r = items(p + 1, "]")) [["l", [for (x = r[0]) if (x[0] == "p") x[1]]], r[1]])
  : isP(p, "~") ? prim(p + 1)
  : T[p][0] == 1 ? (isP(p + 1, "(") ? (let(r = items(p + 2, ")")) [["c", T[p][1], r[0]], r[1]]) : [["i", T[p][1]], p + 1])
  : [["e"], p + 1];
function items(p, cl, acc = []) =
  p >= NT ? [acc, p]
  : isP(p, cl) ? [acc, p + 1]
  : isP(p, ",") ? items(p + 1, cl, acc)
  : (T[p][0] == 1 && isP(p + 1, ":")) ? (let(r = expr(p + 2)) items(r[1], cl, concat(acc, [["k", T[p][1], r[0]]])))
  : (let(r = expr(p)) items(r[1], cl, concat(acc, [["p", r[0]]])));
function postl(n, p) =
  (isP(p, ".") && p + 1 < NT && T[p + 1][0] == 1) ? (isP(p + 2, "(")
      ? (let(r = items(p + 3, ")")) postl(["m", n, T[p + 1][1], r[0]], r[1]))
      : postl(["d", n, T[p + 1][1]], p + 2))
  : isP(p, "[") ? (let(r = expr(p + 1)) postl(["x", n, r[0]], r[1] + 1))
  : [n, p];
function post(p) = let(r = prim(p)) postl(r[0], r[1]);
function unary(p) = isP(p, "-") ? (let(r = unary(p + 1)) [["neg", r[0]], r[1]]) : post(p);
function mull(l, p) = (isP(p, "*") || isP(p, "/")) ? (let(r = unary(p + 1)) mull(["b", T[p][1], l, r[0]], r[1])) : [l, p];
function mul(p) = let(r = unary(p)) mull(r[0], r[1]);
function addl(l, p) = (isP(p, "+") || isP(p, "-") || isP(p, "&")) ? (let(r = mul(p + 1)) addl(["b", T[p][1], l, r[0]], r[1])) : [l, p];
function expr(p) = let(r = mul(p)) addl(r[0], r[1]);

// ---------------------------------------------------------------- statements
function kw(s) = s == "param" || s == "let" || s == "sketch" || s == "frame" || s == "material" || s == "color" || s == "made" || s == "or"
  || s == "bought" || s == "designation" || s == "mass" || s == "check" || s == "keep" || s == "warning" || s == "com" || s == "part";
function skipto(p, d) = p >= NT ? p
  : (isP(p, "(") || isP(p, "[")) ? skipto(p + 1, d + 1)
  : (isP(p, ")") || isP(p, "]")) ? skipto(p + 1, d - 1)
  : d > 0 ? skipto(p + 1, d)
  : (isP(p, "}") || isP(p, "@")) ? p
  : (!isP(p - 1, ",") && T[p][0] == 1 && (kw(T[p][1]) || isP(p + 1, "="))) ? p
  : skipto(p + 1, d);
function pparam(p) = let(q = isP(p + 1, ":") ? p + 3 : p + 1, r = expr(q + 1),
    r2 = isI(r[1], "in") ? (let(a = expr(r[1] + 1), b = isP(a[1], "..") ? expr(a[1] + 1) : a) b[1]) : r[1],
    r3 = (r2 < NT && T[r2][0] == 2) ? r2 + 1 : r2)
  [["param", T[p][1], r[0]], r3];
function pshapes(p, acc = []) = p >= NT ? [acc, p]
  : isP(p, "}") ? [acc, p + 1]
  : (T[p][0] == 1 && isP(p + 1, "=")) ? (let(r = expr(p + 2)) pshapes(r[1], concat(acc, [[T[p][1], r[0]]])))
  : pshapes(skipto(p + 1, 0), acc);
function psketch(p) = let(r = expr(p + 2), at = isI(r[1], "at") ? expr(r[1] + 1) : [undef, r[1]], q = isP(at[1], "{") ? at[1] + 1 : at[1], s = pshapes(q)) [["sketch", T[p][1], r[0], s[0], at[0]], s[1]];
function stmt(p) =
  p >= NT ? [["end"], p]
  : isP(p, "}") ? [["close"], p + 1]
  : isP(p, "@") ? [["sizes"], p + 1]
  : (isP(p, ",") || isP(p, ";") || isP(p, "{")) ? [["skip"], p + 1]
  : isI(p, "partdown") ? [["version", T[p + 1][1]], p + 2]
  : (isI(p, "part") && p + 1 < NT && T[p + 1][0] == 2) ? [["part", T[p + 1][1]], p + 2]
  : isI(p, "assembly") ? [["assembly"], p + 1]
  : (isI(p, "color") && p + 1 < NT && T[p + 1][0] == 2) ? [["color", T[p + 1][1]], p + 2]
  : (isI(p, "param") && p + 1 < NT && T[p + 1][0] == 1) ? pparam(p + 1)
  : (isI(p, "let") && isP(p + 2, "=")) ? (let(r = expr(p + 3)) [["let", T[p + 1][1], r[0]], r[1]])
  : (isI(p, "sketch") && isI(p + 2, "on")) ? psketch(p + 1)
  : (isI(p, "frame") && isP(p + 2, "=")) ? (let(r = expr(p + 3)) [["frame", T[p + 1][1], r[0]], r[1]])
  : (T[p][0] == 1 && isP(p + 1, "=")) ? (let(r = expr(p + 2)) [["feat", T[p][1], r[0]], r[1]])
  : [["skip"], skipto(p + 1, 0)];
SALL = [for (st = stmt(0); st[0][0] != "end"; st = stmt(st[1])) st[0]];
SZI = [for (i = [0 : len(SALL) - 1]) if (SALL[i][0] == "sizes") i][0];
S0 = [for (i = [0 : 1 : SZI - 1]) SALL[i]];
OVS = [for (i = [SZI + 1 : 1 : len(SALL) - 1]) if (SALL[i][0] == "feat") [SALL[i][1], SALL[i][2]]];
function fnd(name, tab, i = 0) = i >= len(tab) ? undef : tab[i][0] == name ? tab[i] : fnd(name, tab, i + 1);
// let f = formula(w, is: ...): every call f(40 mm) is replaced by the formula's own text with the values put in
FM = [for (s = S0) if (s[0] == "let" && s[2][0] == "c" && s[2][1] == "formula")
  [s[1], [for (x = s[2][2]) if (x[0] == "p") x[1][1]], [for (x = s[2][2]) if (x[0] == "k" && x[1] == "is") x[2]][0]]];
WORDKEYS = ["across", "about", "axis", "align", "way", "font", "smooth", "on", "is"];
function xits(its, b) = [for (x = its) x[0] == "p" ? ["p", xp(x[1], b)] : isin(x[1], WORDKEYS) ? x : ["k", x[1], xp(x[2], b)]];
// 3D Builds also takes the values that come first by name: hole(face: b.top, d: 5 mm), rect(w: 40 mm, h: 30 mm)
FIRST = [["extrude", ["sketch", "height"]], ["cut", ["sketch"]], ["revolve", ["sketch"]], ["sweep", ["sketch"]], ["loft", ["sections"]], ["hole", ["face"]], ["thread", ["face"]], ["fillet", ["edges", "r"]], ["chamfer", ["edges", "d"]], ["rib", ["line"]],
  ["rect", ["w", "h"]], ["ellipse", ["w", "h"]], ["ngon", ["sides"]], ["gear", ["teeth"]], ["polygon", ["points"]], ["spline", ["points"]], ["text", ["words"]], ["move", ["s"]], ["turn", ["s", "angle"]], ["offset", ["s", "d"]], ["round", ["s", "r"]],
  ["mirror", ["s", "what"]], ["repeat", ["s", "what"]], ["spin", ["s", "what"]]];
function inplace(f, a) = let(k = fnd(f, FIRST)[1]) (is_undef(k) || len([for (x = a) if (x[0] == "k" && isin(x[1], k)) 1]) == 0) ? a
  : let(P = [for (x = a) if (x[0] != "k") x], N = [for (w = k) [for (x = a) if (x[0] == "k" && x[1] == w) ["p", x[2]]]], free = [for (i = [0 : len(k) - 1]) if (len(N[i]) == 0) i])
    concat([for (i = [0 : len(k) - 1]) if (len(N[i]) > 0) N[i][0] else let(q = P[[for (j = [0 : len(free) - 1]) if (free[j] == i) j][0]]) if (!is_undef(q)) q], [for (j = [len(free) : 1 : len(P) - 1]) P[j]], [for (x = a) if (x[0] == "k" && !isin(x[1], k)) x]);
// In a customiser people can type words of their own (typed) in place of the ones in the part. fit: how wide they may be
function retype(a) = let(w = a[0][1][0] == "s" ? [for (t = typed) if (t[0] == a[0][1][1]) t] : []) len(w) == 0 ? a
  : concat([["p", ["s", w[0][1]]]], [for (i = [1 : 1 : len(a) - 1]) a[i]], w[0][2] > 0 ? [["k", "fit", ["n", w[0][2]]]] : []);
function xp(n, b = []) = let(t = n[0])
  t == "i" ? (let(f = fnd(n[1], b)) is_undef(f) ? n : f[1])
  : t == "c" ? (let(f = fnd(n[1], FM), its = xits(n[2], n[1] == "plot" ? [for (q = b) if (q[0] != n[2][0][1][1]) q] : b))
      is_undef(f) ? ["c", n[1], n[1] == "text" && len(typed) > 0 ? retype(inplace(n[1], its)) : inplace(n[1], its)] : is_undef(f[2]) ? n : (let(v = [for (x = its) if (x[0] == "p") x[1]]) xp(f[2], [for (i = [0 : 1 : len(f[1]) - 1]) [f[1][i], v[i]]])))
  : t == "neg" ? ["neg", xp(n[1], b)] : t == "l" ? ["l", [for (x = n[1]) xp(x, b)]] : t == "x" ? ["x", xp(n[1], b), xp(n[2], b)]
  : t == "b" ? ["b", n[1], xp(n[2], b), xp(n[3], b)] : t == "d" ? ["d", xp(n[1], b), n[2]] : t == "m" ? ["m", xp(n[1], b), n[2], xits(n[3], b)] : n;
S = [for (s = S0) (s[0] == "param" || s[0] == "let") ? ((s[2][0] == "c" && s[2][1] == "formula") ? ["skip"] : [s[0], s[1], xp(s[2])])
  : (s[0] == "feat" || s[0] == "frame") ? [s[0], s[1], xp(s[2])]
  : s[0] == "sketch" ? ["sketch", s[1], xp(s[2]), [for (q = s[3]) [q[0], xp(q[1])]], is_undef(s[4]) ? undef : xp(s[4])] : s];

// ---------------------------------------------------------------- values
function pa(a, k) = [for (x = a) if (x[0] == "p") x[1]][k];
function na(a, key) = [for (x = a) if (x[0] == "k" && x[1] == key) x[2]][0];
function nv(a, key, def) = let(n = na(a, key)) is_undef(n) ? def : ev(n);
function idn(n) = (!is_undef(n) && n[0] == "i") ? n[1] : undef;
function has(a, key) = !is_undef(na(a, key));
function evl(n, e) = is_undef(e) ? ev(n, E) : ev(n, e);
function ev(n, e) = let(e = is_undef(e) ? E : e, t = n[0])
  t == "n" ? n[1] : t == "s" ? n[1]
  : t == "i" ? (n[1] == "pi" ? PI : n[1] == "true" ? true : n[1] == "false" ? false : (let(f = fnd(n[1], e)) is_undef(f) ? undef : f[1]))
  : t == "neg" ? -ev(n[1], e)
  : t == "l" ? [for (x = n[1]) ev(x, e)]
  : t == "x" ? ev(n[1], e)[ev(n[2], e)]
  : t == "b" ? (let(a = ev(n[2], e), b = ev(n[3], e)) n[1] == "+" ? a + b : n[1] == "-" ? a - b : n[1] == "*" ? a * b : n[1] == "/" ? a / b : undef)
  : t == "c" ? evc(n[1], n[2], e)
  : undef;
function a0(a, e) = ev(pa(a, 0), e);
function a1(a, e) = ev(pa(a, 1), e);
function kv(a, key, e, def) = let(n = na(a, key)) is_undef(n) ? def : ev(n, e);
function evc(f, a, e) =
  f == "min" ? min([for (x = a) ev(x[1], e)]) : f == "max" ? max([for (x = a) ev(x[1], e)])
  : f == "abs" ? abs(a0(a, e)) : f == "sqrt" ? sqrt(a0(a, e)) : f == "sin" ? sin(a0(a, e)) : f == "cos" ? cos(a0(a, e)) : f == "tan" ? tan(a0(a, e))
  : f == "asin" ? asin(a0(a, e)) : f == "acos" ? acos(a0(a, e)) : f == "atan" ? atan(a0(a, e)) : f == "atan2" ? atan2(a0(a, e), a1(a, e))
  : f == "floor" ? floor(a0(a, e)) : f == "ceil" ? ceil(a0(a, e)) : f == "round" ? round(a0(a, e))
  : f == "row" ? (let(p = kv(a, "from", e), q = kv(a, "to", e), c = kv(a, "count", e, 2)) [for (i = [0 : c - 1]) c == 1 ? p : p + (q - p) * i / (c - 1)])
  : f == "grid" ? (let(o = kv(a, "center", e, [0, 0]), c = kv(a, "count", e), s = kv(a, "step", e))
      [for (j = [0 : c[1] - 1]) for (i = [0 : c[0] - 1]) o + [(i - (c[0] - 1) / 2) * s[0], (j - (c[1] - 1) / 2) * s[1]]])
  : f == "ring" ? (let(o = kv(a, "center", e, [0, 0]), r = has(a, "r") ? kv(a, "r", e) : kv(a, "d", e) / 2, c = kv(a, "count", e), s = kv(a, "start", e, 0),
        st = kv(a, "step", e, 360 / c)) [for (i = [0 : c - 1]) o + r * [cos(s + i * st), sin(s + i * st)]])
  : f == "mirrored" ? (let(p = a0(a, e), w = idn(na(a, "across")))
      concat(p, w == "x" || w == "both" ? [for (q = p) [q[0], -q[1]]] : [], w == "y" || w == "both" ? [for (q = p) [-q[0], q[1]]] : [],
        w == "both" ? [for (q = p) [-q[0], -q[1]]] : []))
  : f == "plot" ? (let(v = idn(pa(a, 0)), p = kv(a, "from", e, 0), q = kv(a, "to", e, 1), c = kv(a, "count", e, 2), at = na(a, "at"))
      [for (i = [0 : 1 : c - 1]) ev(at, concat([[v, c == 1 ? p : p + (q - p) * i / (c - 1)]], e))])
  : f == "spread" ? spread_pts(a, e)
  : undef;
function evstep(st) = let(k = st[0], e = st[1], s = S[k], o = (s[0] == "param") ? fnd(s[1], OVS) : undef)
  [k + 1, (s[0] == "param" || s[0] == "let") ? concat(e, [[s[1], is_undef(o) ? ev(s[2], e) : ev(o[1], e)]]) : e];
E = [for (st = [0, []]; st[0] <= len(S); st = evstep(st)) if (st[0] == len(S)) st[1]][0];
VFUN = ["min", "max", "abs", "sqrt", "sin", "cos", "tan", "asin", "acos", "atan", "atan2", "floor", "ceil", "round", "row", "grid", "ring", "mirrored", "plot", "spread", "from"];
// what in a value can't be worked out, as words for the plate. b = names that are bound here (a plot's own letter)
function vbad(n, b = []) = let(t = n[0])
  t == "i" ? ((n[1] == "pi" || n[1] == "true" || n[1] == "false" || isin(n[1], b) || !is_undef(fnd(n[1], E))) ? [] : [str("the name ", n[1], " (not a size)")])
  : t == "b" ? concat(vbad(n[2], b), vbad(n[3], b)) : t == "neg" ? vbad(n[1], b) : t == "l" ? [for (x = n[1]) each vbad(x, b)] : t == "x" ? concat(vbad(n[1], b), vbad(n[2], b))
  : t == "d" ? [str("a value from somewhere else (", idn(n[1]), ".", n[2], ")")]
  : t == "m" ? ["a value from somewhere else"]
  : t == "c" ? (!isin(n[1], VFUN) ? [str(n[1], "() as a value")] : n[1] == "from" ? []
      : let(b2 = n[1] == "plot" ? concat(b, [n[2][0][1][1]]) : b) [for (i = [0 : 1 : len(n[2]) - 1]) let(x = n[2][i])
          if (!(x[0] == "k" && isin(x[1], WORDKEYS)) && !(n[1] == "spread" && i == 0)) each vbad(x[0] == "p" ? x[1] : x[2], b2)])
  : t == "e" ? ["part of a formula"] : [];
BADSIZES = [for (o = OVS) if (is_undef(fnd(o[0], E)) || len([for (s = S) if (s[0] == "param" && s[1] == o[0]) 1]) == 0) o[0]];

// ---------------------------------------------------------------- numbers that don't work
// 3D Builds refuses a value that has no answer (the square root of a negative number) and a size of 0 or less. So does this.
function wh(v) = str(round(v * 1000) / 1000);
function nosum(f, v) = !is_num(v) ? [] : f == "sqrt" ? (v < 0 ? [str("sqrt of a negative number (", wh(v), ")")] : [])
  : (f == "asin" || f == "acos") ? (abs(v) > 1 ? [str(f, " takes a number from -1 to 1, and this is ", v)] : [])
  : f == "tan" ? (abs(cos(v)) < 1e-12 ? [str("tan of ", wh(v), " degrees has no value")] : []) : [];
function risky(n) = let(t = n[0]) t == "b" ? n[1] == "/" || risky(n[2]) || risky(n[3]) : (t == "neg" || t == "x" || t == "d") ? risky(n[1]) || (t == "x" && risky(n[2]))
  : t == "l" ? len([for (x = n[1]) if (risky(x)) 1]) > 0 : t == "c" ? isin(n[1], ["sqrt", "asin", "acos", "tan"]) || len([for (x = n[2]) if (risky(x[0] == "p" ? x[1] : x[2])) 1]) > 0 : false;
// the sums in a value that have no answer; e = the values that names stand for
function sums(n, e) = let(t = n[0])
  t == "b" ? concat(sums(n[2], e), sums(n[3], e), (n[1] == "/" && ev(n[3], e) == 0) ? ["this divides by zero"] : [])
  : t == "l" ? [for (x = n[1]) each sums(x, e)] : (t == "neg" || t == "d" || t == "m") ? sums(n[1], e) : t == "x" ? concat(sums(n[1], e), sums(n[2], e))
  : t != "c" ? []
  : n[1] == "plot" ? (let(a = n[2], at = na(a, "at"), v = idn(pa(a, 0)), p = kv(a, "from", e, 0), q = kv(a, "to", e, 1), c = kv(a, "count", e, 2),
        own = [for (x = a) if (x[0] == "k" && x[1] != "at") each sums(x[2], e)])
      (len(own) > 0 || !is_num(c) || is_undef(at) || !risky(at)) ? own
      : let(all = [for (i = [0 : 1 : c - 1]) each sums(at, concat([[v, c == 1 ? p : p + (q - p) * i / (c - 1)]], e))]) len(all) > 0 ? [all[0]] : [])
  : concat([for (x = n[2]) each sums(x[0] == "p" ? x[1] : x[2], e)], nosum(n[1], is_undef(pa(n[2], 0)) ? undef : a0(n[2], e)));
// sizes, corner radii and counts that can't be
function over0(v, what = "a size") = (is_num(v) && !(v > 0)) ? [str(what, " must be more than 0, and this is ", wh(v))] : [];
function whole(v, lo) = (is_num(v) && !(v >= lo && v == round(v))) ? [str("a count must be a whole number, ", lo, " or more, and this is ", wh(v))] : [];
function over0k(a, keys) = [for (k = keys) if (has(a, k)) each over0(nv(a, k))];
function counts(n) = let(t = n[0])   // the counts in a list of points
  t == "c" ? concat(n[1] == "ring" ? over0k(n[2], ["d", "r"]) : [], (isin(n[1], ["ring", "row", "plot"]) && has(n[2], "count")) ? whole(nv(n[2], "count"), 1) : [],
    (n[1] == "grid" && has(n[2], "count")) ? [for (v = pts2(nv(n[2], "count"))[0]) each whole(v, 1)] : [], [for (x = n[2]) each counts(x[0] == "p" ? x[1] : x[2])])
  : t == "l" ? [for (x = n[1]) each counts(x)] : t == "b" ? concat(counts(n[2]), counts(n[3])) : (t == "neg" || t == "x") ? counts(n[1]) : [];
function radii(r, most) = [for (v = is_list(r) ? r : [r]) if (is_num(v) && v < 0) str("a corner's radius can't be ", wh(v))][0];
function cornerbad(f, a) = !has(a, "corner") ? [] : let(r = nv(a, "corner"), neg = radii(r))
  !is_undef(neg) ? [neg]
  : f == "rect" ? (let(m = min(a0(a), a1(a)) / 2) (is_num(r) && is_num(m) && r > m + 1e-6) ? [str("this corner radius is too large: ", wh(m), " mm is the most")] : [])
  : f == "polygon" ? (let(P = a0(a), n = len(P), w = [for (i = [0 : 1 : n - 1]) let(th = corner_th(P[i], P[(i + n - 1) % n], P[(i + 1) % n]), v = is_list(r) ? r[i] : r) (!is_num(v) || v <= 0 || th < 0.5 || th > 89.5) ? 0 : v / tan(th)],
        big = [for (i = [0 : 1 : n - 1]) let(j = (i + 1) % n) if (w[i] + w[j] > norm(P[j] - P[i]) + 1e-6) P[w[i] >= w[j] ? i : j]])
      len(big) > 0 ? [str("this corner radius is too large at [", wh(big[0][0]), ", ", wh(big[0][1]), "]")] : [])
  : [];
// does an outline cross itself?
function side(a, b, p) = let(u = b - a, L = norm(u)) L < 1e-9 ? 0 : let(d = (u[0] * (p[1] - a[1]) - u[1] * (p[0] - a[0])) / L) abs(d) < 1e-4 ? 0 : sign(d);
function crossat(P) = let(n = len(P)) n > 120 ? [] : [for (i = [0 : 1 : n - 3]) let(a = P[i], b = P[i + 1], x0 = min(a[0], b[0]), x1 = max(a[0], b[0]), y0 = min(a[1], b[1]), y1 = max(a[1], b[1]))
  for (j = [i + 2 : 1 : (i == 0 ? n - 2 : n - 1)]) let(c = P[j], d = P[(j + 1) % n])
    if (max(c[0], d[0]) > x0 && min(c[0], d[0]) < x1 && max(c[1], d[1]) > y0 && min(c[1], d[1]) < y1 && side(a, b, c) * side(a, b, d) < 0 && side(c, d, a) * side(c, d, b) < 0)
      let(u = b - a, v = d - c, k = ((c[0] - a[0]) * v[1] - (c[1] - a[1]) * v[0]) / (u[0] * v[1] - u[1] * v[0])) a + u * k];
function outline(P) = (!is_list(P) || len([for (q = P) if (!is_list(q) || !is_num(q[0]) || !is_num(q[1])) 1]) > 0) ? []
  : len(P) < 3 ? [str("a polygon needs 3 points, and this has ", len(P))]
  : abs(area2(P)) < 1e-6 ? ["the outline has no area"]
  : let(x = crossat(P)) len(x) > 0 ? [str("the outline crosses itself at [", wh(x[0][0]), ", ", wh(x[0][1]), "]")] : [];
function sizes(n) = let(t = n[0])
  t == "b" ? concat(sizes(n[2]), sizes(n[3])) : t != "c" ? [] : let(f = n[1], a = n[2])
    f == "rect" || f == "ellipse" ? (let(s = concat(over0(a0(a)), over0(a1(a)))) len(s) > 0 ? s : cornerbad(f, a))
    : f == "circle" ? over0k(a, ["d", "r"]) : f == "slot" ? (has(a, "width") ? over0k(a, ["width"]) : ["slot needs its two ends and width:"]) : f == "stroke" ? over0k(a, ["width"]) : f == "text" ? over0k(a, ["height"])
    : f == "ngon" ? concat(whole(a0(a), 3), over0k(a, ["d", "r", "across"])) : f == "polygon" ? (let(c = counts(pa(a, 0)), o = len(c) > 0 ? c : outline(a0(a))) len(o) > 0 ? o : cornerbad(f, a))
    : f == "gear" ? whole(a0(a), 5) : f == "round" ? concat(over0(a1(a)), sizes(pa(a, 0))) : f == "spin" ? concat(has(a, "count") ? whole(nv(a, "count"), 1) : [], sizes(pa(a, 0)))
    : f == "repeat" ? concat(has(a, "at") ? counts(na(a, "at")) : [], sizes(pa(a, 0)))
    : isin(f, ["move", "turn", "mirror", "offset"]) ? sizes(pa(a, 0)) : [];
function fsizes(f, a) =
  f == "extrude" ? over0(a1(a), "the height") : f == "cut" ? over0k(a, ["depth", "d"]) : (f == "fillet" || f == "chamfer") ? over0(a1(a))
  : f == "hole" ? concat(over0k(a, ["d", "depth", "counterbore_d", "counterbore_depth", "countersink_d"]), has(a, "at") ? counts(na(a, "at")) : [], [for (k = ["counterbore_d", "countersink_d"]) if (has(a, k) && has(a, "d") && nv(a, k) <= nv(a, "d")) str(k, ": must be larger than the hole")]) : f == "shell" ? over0k(a, ["wall"])
  : f == "tube" ? concat(over0k(a, ["d", "wall"]), (has(a, "d") && has(a, "wall") && nv(a, "wall") * 2 >= nv(a, "d")) ? ["the wall must be less than half the tube's diameter"] : []) : f == "thread" ? over0k(a, ["pitch", "length"]) : (f == "repeat" || f == "spin") ? concat(has(a, "count") ? whole(nv(a, "count"), 2) : [], has(a, "at") ? counts(na(a, "at")) : [])
  : f == "revolve" ? (let(g = nv(a, "angle")) (is_num(g) && (g == 0 || abs(g) > 360)) ? [str("the angle goes up to 360 degrees and isn't 0, and this is ", wh(g))] : []) : [];
// [name, what is wrong], one for each line of the part that has something wrong. A line that uses such a value isn't named again.
function startsw(s, a) = len(s) >= len(a) && len([for (i = [0 : 1 : len(a) - 1]) if (s[i] != a[i]) 1]) == 0;
NUMBAD = [for (s = S) let(w = (s[0] == "param" || s[0] == "let") ? sums(s[2], E)
    : s[0] == "sketch" ? (let(m = [for (q = s[3]) each sums(q[1], E)]) len(m) > 0 ? m : [for (q = s[3]) each sizes(q[1])])
    : s[0] == "feat" && s[2][0] == "c" ? (let(m = sums(s[2], E)) len(m) > 0 ? m : fsizes(s[2][1], s[2][2])) : []) if (len(w) > 0) [s[1], w[0]]];
NUMOVS = [for (o = OVS) let(w = sums(o[1], E)) if (len(w) > 0) [o[0], w[0]]];
NUMERR = [for (b = concat(NUMBAD, NUMOVS)) str(b[0], ": ", b[1])];

// ---------------------------------------------------------------- flat shapes
EDGED = len([for (s = S) if (s[0] == "feat" && s[2][0] == "c" && (s[2][1] == "fillet" || s[2][1] == "chamfer")) 1]) > 0;   // is any edge rounded?
// a sketch: [name, plane, shapes with every round() worked out, its at, the shapes that are drawn, the shapes as written]
SK = [for (s = S) if (s[0] == "sketch") let(bad = [for (q = s[3]) each badshape(q[1], s[3])], p = len(bad) > 0 ? s[3] : prepall(s[3]), u = used(s[3]))
  [s[1], s[2], p, s[4], [for (q = p) if (!isin(q[0], u)) q], s[3], bad]];
function skidx(name, i = 0) = i >= len(SK) ? undef : SK[i][0] == name ? i : skidx(name, i + 1);
function ids(n, shp = false) = let(t = n[0])   // shp: only names that stand for a shape
  t == "i" ? [n[1]] : t == "b" ? concat(ids(n[2], shp), ids(n[3], shp)) : t == "neg" ? ids(n[1])
  : t == "c" ? [for (i = [0 : 1 : len(n[2]) - 1]) let(x = n[2][i]) if (!(shp && (x[0] == "k" || i > 0))) each ids(x[0] == "p" ? x[1] : x[2], shp)] : t == "l" ? [for (x = n[1]) each ids(x)]
  : (t == "d" || t == "m" || t == "x") ? ids(n[1]) : [];
function used(shapes) = [for (s = shapes) each ids(s[1], true)];
function isin(x, v) = len([for (y = v) if (y == x) 1]) > 0;
function hastext(n) = let(t = n[0]) t == "b" ? concat(hastext(n[2]), hastext(n[3])) : t == "c" ? concat((n[1] == "text" && !has(n[2], "font")) ? [1] : [], [for (x = n[2]) if (x[0] == "p") each hastext(x[1])]) : [];
TEXTS = len([for (sk = SK) for (s = sk[5]) each hastext(s[1])]);
// names of flat shapes that can't be drawn
function badkeys(f, a, tab) = let(ok = fnd(f, tab)[1]) [for (x = a) if (x[0] == "k" && !isin(x[1], ok)) str(f, " with ", x[1], ":")];
function badshape(n, shapes) = let(t = n[0])
  t == "b" ? concat(badshape(n[2], shapes), badshape(n[3], shapes))
  : t == "i" ? (is_undef(fnd(n[1], shapes)) ? [str("shape ", n[1])] : [])
  : t == "c" ? (!isin(n[1], SHAPES_OK) ? [n[1] == "spline" ? "spline (use a path of arcs)" : str(n[1], "()")]
      : let(f = n[1], a = n[2], sub = isin(f, ["move", "turn", "mirror", "offset", "round", "repeat", "spin"]), segs = f == "path" || (f == "stroke" && len([for (x = a) if (x[0] == "p") 1]) > 1), first = f == "stroke" && !segs)
        concat(badkeys(f, a, SHKEYS), (f == "stroke" && !strokeok(a)) ? ["stroke that bends tighter than its own width"] : [],
          segs ? [for (x = a) if (x[0] == "p" && x[1][0] == "c" && x[1][1] != "line" && x[1][1] != "arc" && x[1][1] != "spline") str(x[1][1], " in a path (use arcs)")] : [],
          sub ? badshape(pa(a, 0), shapes) : [],
          [for (i = [0 : 1 : len(a) - 1]) let(x = a[i]) if (!(sub && i == 0) && !(x[0] == "k" && isin(x[1], WORDKEYS))) each (x[0] == "p" && x[1][0] == "c" && (x[1][1] == "line" || x[1][1] == "arc" || x[1][1] == "spline"))
            ? [for (y = x[1][2]) if (!(y[0] == "k" && isin(y[1], WORDKEYS))) each vbad(y[0] == "p" ? y[1] : y[2])] : vbad(x[0] == "p" ? x[1] : x[2])]))
  : t == "neg" || t == "n" ? ["a number as a shape"] : [str("a shape from another feature")];
function rot2(p, a) = [p[0] * cos(a) - p[1] * sin(a), p[0] * sin(a) + p[1] * cos(a)];
function u2(v) = v / norm(v);
// numbers on a grid of about a millionth: two faces worked out in different ways then land on the same plane
function sn(v) = is_list(v) ? [for (x = v) sn(x)] : is_num(v) ? round(v * 1048576) / 1048576 : v;
function sd(v) = [for (x = v) abs(x) < 1e-9 ? 0 : abs(x) > 1 - 1e-9 ? sign(x) : x];
// polygon with rounded corners
function corner_th(P, A, B) = acos(max(-1, min(1, u2(A - P) * u2(B - P)))) / 2;
function corner_pts(P, A, B, d) = let(a = u2(A - P), b = u2(B - P), th = corner_th(P, A, B))
  (d <= 0 || th < 0.5 || th > 89.5) ? [P]
  : let(rr = d * tan(th), c = P + u2(a + b) * rr / sin(th),
      t1 = P + a * d, t2 = P + b * d, a1 = atan2(t1[1] - c[1], t1[0] - c[0]), a2r = atan2(t2[1] - c[1], t2[0] - c[0]),
      da = ((a2r - a1 + 540) % 360) - 180, k = max(2, ceil(abs(da) / 6)))
    [for (i = [0 : k]) c + rr * [cos(a1 + da * i / k), sin(a1 + da * i / k)]];
// Each corner's round takes a length d of both its edges. Two rounds on one edge share it only when they would overlap
// (the kernel leaves a 4 mm corner at 4 mm on a 5.5 mm side whose other corner is square).
function rpoly(pts, rad) = let(n = len(pts),
    th = [for (i = [0 : n - 1]) corner_th(pts[i], pts[(i + n - 1) % n], pts[(i + 1) % n])],
    want = [for (i = [0 : n - 1]) let(r = is_list(rad) ? (is_undef(rad[i]) ? 0 : rad[i]) : rad) (r <= 0 || th[i] < 0.5 || th[i] > 89.5) ? 0 : r / tan(th[i])],
    fit = [for (i = [0 : n - 1]) let(j = (i + 1) % n, L = norm(pts[j] - pts[i]), sum = want[i] + want[j]) sum > 0.998 * L ? 0.998 * L / sum : 1])
  [for (i = [0 : n - 1]) each corner_pts(pts[i], pts[(i + n - 1) % n], pts[(i + 1) % n], want[i] * min(fit[i], fit[(i + n - 1) % n]))];
function rect_pts(a) = let(w = a0(a), h = a1(a), c = nv(a, "center", [0, 0]), tu = nv(a, "turn", 0), r = nv(a, "corner", 0))
  [for (p = rpoly([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]], r)) rot2(p, tu) + c];
function ngon_pts(a) = let(n = a0(a), R = has(a, "across") ? nv(a, "across") / 2 / cos(180 / n) : has(a, "r") ? nv(a, "r") : nv(a, "d", 10) / 2,
    c = nv(a, "center", [0, 0]), tu = nv(a, "turn", 0)) [for (i = [0 : n - 1]) c + R * [cos(tu + 360 * i / n), sin(tu + 360 * i / n)]];
function arc_to(p0, sg) = let(a = sg[2], p1 = ev(pa(a, 0)), cw = idn(na(a, "way")) == "cw")
  has(a, "through") ? arc3(p0, nv(a, "through"), p1)
  : let(c = has(a, "center") ? nv(a, "center")
        : (let(r = nv(a, "radius"), ch = p1 - p0, d = norm(ch), h = sqrt(max(0, r * r - d * d / 4)), left = [-ch[1], ch[0]] / d)
            (p0 + p1) / 2 + left * (cw ? -h : h)))
    arc_c(p0, p1, c, cw);
function arc_c(p0, p1, c, cw) = let(r = norm(p0 - c), a1 = atan2(p0[1] - c[1], p0[0] - c[0]), a2r = atan2(p1[1] - c[1], p1[0] - c[0]),
    da0 = ((a2r - a1) % 360 + 360) % 360, da = cw ? (da0 == 0 ? -360 : da0 - 360) : (da0 == 0 ? 360 : da0), k = max(2, ceil(abs(da) / 3)))
  [for (i = [1 : k]) i == k ? p1 : c + r * [cos(a1 + da * i / k), sin(a1 + da * i / k)]];
function arc3(p0, pm, p1) = let(ax = p0[0], ay = p0[1], bx = pm[0], by = pm[1], cx = p1[0], cy = p1[1],
    dd = 2 * (ax * (by - cy) + bx * (cy - ay) + cx * (ay - by)),
    ux = ((ax * ax + ay * ay) * (by - cy) + (bx * bx + by * by) * (cy - ay) + (cx * cx + cy * cy) * (ay - by)) / dd,
    uy = ((ax * ax + ay * ay) * (cx - bx) + (bx * bx + by * by) * (ax - cx) + (cx * cx + cy * cy) * (bx - ax)) / dd,
    cr = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax))
  arc_c(p0, p1, [ux, uy], cr < 0);
function path_pts(a) = let(segs = [for (x = a) if (x[0] == "p") x[1]])
  [for (st = [0, [ev(segs[0])]]; st[0] < len(segs); st = pstep(st, segs)) if (st[0] == len(segs) - 1) st[1]][0];
function pstep(st, segs) = let(k = st[0] + 1, pts = st[1], sg = segs[k], last = pts[len(pts) - 1])
  k >= len(segs) ? [k, pts] : sg[1] == "line" ? [k, concat(pts, [ev(pa(sg[2], 0))])] : sg[1] == "arc" ? [k, concat(pts, arc_to(last, sg))] : sg[1] == "spline" ? [k, concat(pts, let(Q = smooth_pts(concat([last], ev(pa(sg[2], 0))), true)) [for (i = [1 : len(Q) - 1]) Q[i]])] : [k, pts];
function slot_pts(a) = let(p = nv(a, "from"), q = nv(a, "to"), w = nv(a, "width"), r1 = w / 2, r2 = nv(a, "end_width", w) / 2, D = norm(q - p), n = seg(r1))
  D <= abs(r1 - r2) + 1e-6 ? circ_pts(r1 >= r2 ? p : q, max(r1, r2)) : let(f = atan2(q[1] - p[1], q[0] - p[0]), b = acos((r1 - r2) / D), k = n / 2)
    concat([for (i = [0 : k]) let(g = f + b + (360 - 2 * b) * i / k) p + r1 * [cos(g), sin(g)]], [for (i = [0 : k]) let(g = f - b + 2 * b * i / k) q + r2 * [cos(g), sin(g)]]);
function circ_pts(c, r) = let(n = seg(r)) [for (i = [0 : n - 1]) c + r * [cos(360 * i / n), sin(360 * i / n)]];
// gear(teeth, module:): each flank is four flats on the involute, the root is square, one tooth on +x (measured on the kernel, to 0.005 mm)
function gear_pts(a) = let(z = a0(a), m = nv(a, "module"), pa_ = nv(a, "pressure_angle", 20), ins = nv(a, "inside", false), bl = nv(a, "backlash", 0.01 * m), x = nv(a, "shift", 0),
    rp = m * z / 2, rb = rp * cos(pa_), ra = rp + m * (x + (ins ? 1.25 : 1)), rf = rp - m * ((ins ? 1 : 1.25) - x), D = 180 / PI,
    inv = function(t) t * D - atan(t), t1 = sqrt(max(0, ra * ra / rb / rb - 1)), t0 = sqrt(max(0, rf * rf / rb / rb - 1)), nf = nv(a, "arcs", false) ? 12 : 4, dt = (t1 - t0) / nf,
    sag = pow(rb * (t1 - dt / 2) * dt, 2) / 8 / (rb * (t1 - dt / 2)), h = 90 / z + 2 * x * tan(pa_) / z * D + (ins ? 1 : -1) * bl / 2 / rp * D + (ins ? sag / rb * D : 0) + inv(tan(pa_)),
    fl = concat(rf < rb - 1e-6 ? [[h, rf]] : [], [for (i = [0 : nf]) let(t = t0 + dt * i) [h - inv(t), rb * sqrt(1 + t * t)]]), k = len(fl), c = nv(a, "center", [0, 0]), tu = nv(a, "turn", 0))
  [for (i = [0 : z - 1]) each concat([for (q = fl) c + q[1] * [cos(tu + 360 * i / z - q[0]), sin(tu + 360 * i / z - q[0])]], [for (j = [k - 1 : -1 : 0]) let(q = fl[j]) c + q[1] * [cos(tu + 360 * i / z + q[0]), sin(tu + 360 * i / z + q[0])]])];
// a line with a width: square ends, corners carried to a point
function stroke_line(a) = let(v = a0(a)) (is_list(v) && is_list(v[0])) ? v : path_pts(a);
// a curve tighter than half the width would fold over itself
function strokeok(a) = let(Q = stroke_pts(a), n = len(Q) / 2, P = stroke_line(a)) len([for (i = [0 : 1 : n - 2]) let(d = P[i + 1] - P[i]) if ((Q[i + 1] - Q[i]) * d < 0 || (Q[2 * n - 2 - i] - Q[2 * n - 1 - i]) * d < 0) 1]) == 0;
function stroke_pts(a) = let(P = stroke_line(a), h = nv(a, "width", 1) / 2, k = len(P),
    side = function(g) [for (i = [0 : k - 1]) let(d1 = i > 0 ? u2(P[i] - P[i - 1]) : u2(P[1] - P[0]), d2 = i < k - 1 ? u2(P[i + 1] - P[i]) : d1, n1 = [-d1[1], d1[0]], n2 = [-d2[1], d2[0]]) P[i] + g * (n1 + n2) / (1 + n1 * n2)],
    L = side(h), Q = side(-h)) concat(Q, [for (i = [k - 1 : -1 : 0]) L[i]]);
// the kernel's own four typefaces, which MakerWorld has too, each with its capitals' height as a share of the size
FONTS = [["sans", "Poppins:style=Medium", 0.695], ["bold", "Poppins:style=Bold", 0.702], ["serif", "Lora:style=SemiBold", 0.7], ["mono", "Geist Mono:style=SemiBold", 0.71]];
// how wide each letter is, from the space to the ~, in thousandths of the type size; one number where all are the same
LETTERS = [["sans", [260, 321, 323, 872, 650, 794, 761, 172, 492, 492, 504, 714, 225, 585, 241, 514, 641, 350, 577, 594, 647, 639, 642, 560, 638, 635, 245, 304, 612, 774, 590, 538, 1025, 697, 630, 773, 709, 524, 515, 773, 705, 264, 564, 633, 444, 882, 721, 784, 595, 787, 632, 604, 564, 690, 694, 999, 660, 605, 558, 485, 717, 484, 654, 798, 254, 678, 678, 600, 678, 617, 332, 678, 649, 264, 264, 554, 264, 1039, 649, 638, 678, 678, 384, 534, 372, 649, 576, 825, 499, 582, 471, 516, 324, 516, 553]],
  ["bold", [212, 392, 411, 904, 658, 870, 798, 221, 477, 477, 534, 628, 287, 580, 282, 453, 652, 376, 571, 605, 677, 650, 637, 535, 648, 615, 284, 347, 551, 696, 541, 538, 1080, 737, 659, 762, 727, 541, 547, 762, 731, 295, 578, 697, 477, 918, 752, 786, 624, 788, 652, 615, 591, 705, 730, 1052, 715, 671, 596, 510, 802, 510, 709, 780, 291, 679, 679, 605, 679, 616, 360, 679, 674, 295, 294, 618, 295, 1059, 674, 637, 679, 679, 428, 558, 406, 674, 626, 866, 588, 632, 496, 499, 291, 499, 636]],
  ["serif", [263, 261, 333, 857, 568, 893, 678, 195, 299, 299, 529, 530, 251, 477, 237, 696, 631, 392, 534, 559, 545, 542, 576, 466, 569, 577, 250, 266, 530, 530, 530, 493, 794, 654, 648, 692, 754, 623, 563, 756, 798, 370, 425, 702, 595, 954, 769, 777, 628, 779, 667, 588, 647, 757, 690, 1009, 682, 656, 606, 377, 696, 377, 823, 798, 433, 521, 576, 523, 597, 539, 359, 556, 614, 312, 288, 575, 299, 911, 628, 572, 600, 574, 464, 478, 404, 611, 527, 808, 542, 543, 513, 357, 250, 357, 530]],
  ["mono", 600]];
function wordwidth(a) = let(f = font_of(a), w = fnd(f[0], LETTERS)[1], s = a0(a)) nv(a, "height", 5) / f[2] / 1000 * ([for (c = s) let(o = ord(c)) !is_list(w) ? w : o > 31 && o < 127 ? w[o - 32] : o > 11903 ? 1000 : 700] * [for (c = s) 1]);
// Words that someone typed get smaller when they are wider than they may be, and stay at the same middle height
function wordfit(a) = (!has(a, "fit") || len(a0(a)) == 0) ? 1 : min(1, nv(a, "fit") / wordwidth(a));
function font_of(a) = let(f = fnd(idn(na(a, "font")), FONTS)) is_undef(f) ? FONTS[0] : f;
module sh(n, shapes) {
  t = n[0];
  if (t == "i") { f = fnd(n[1], shapes); if (!is_undef(f)) sh(f[1], shapes); }
  else if (t == "eo") poly_eo(n[1]);
  else if (t == "rnd") {   // [tree, pieces to add, pieces to take off, round places [centre, reach, convex], r]: see roundnode
    offset(delta = -0.003) offset(delta = 0.003)   // closes the hairlines where the pieces meet
    union() { difference() { union() { sh(n[1], shapes); for (q = n[2]) polygon(q); } for (q = n[3]) polygon(q);
        for (z = n[4]) if (z[2]) difference() { translate(z[0]) circle(z[1]); rounded(z[3]) sh(n[1], shapes); } }
      // an inside corner is filled looking only at what lies round it, or a narrow gap further out would be filled as well
      for (z = n[4]) if (!z[2]) intersection() { translate(z[0]) circle(z[1], $fn = 64); offset(r = -z[3], $fn = 128) offset(r = z[3], $fn = 128) intersection() { translate(z[0]) circle(z[1] * 1.02, $fn = 64); sh(n[1], shapes); } } }
  }
  else if (t == "rnd0") rounded(n[2]) sh(n[1], shapes);
  else if (t == "b") {
    if (n[1] == "+") { sh(n[2], shapes); sh(n[3], shapes); }
    else if (n[1] == "-") difference() { sh(n[2], shapes); sh(n[3], shapes); }
    else intersection() { sh(n[2], shapes); sh(n[3], shapes); }
  }
  else if (t == "c") {
    f = n[1]; a = n[2];
    if (f == "rect") polygon(sn(rect_pts(a)));
    else if (f == "circle") { r = has(a, "r") ? nv(a, "r") : nv(a, "d") / 2; translate(nv(a, "center", [0, 0])) circle(r = r, $fn = seg(r)); }
    else if (f == "ellipse") translate(nv(a, "center", [0, 0])) rotate(nv(a, "turn", 0)) scale([a0(a), a1(a)]) circle(d = 1, $fn = seg(max(a0(a), a1(a)) / 2));
    else if (f == "slot") polygon(slot_pts(a));
    else if (f == "polygon") polygon(sn(rpoly(a0(a), nv(a, "corner", 0))));
    else if (f == "ngon") polygon(ngon_pts(a));
    else if (f == "gear") polygon(gear_pts(a));
    else if (f == "path") polygon(sn(path_pts(a)));
    else if (f == "stroke") polygon(stroke_pts(a));
    else if (f == "move") translate(nv(a, "by", [0, 0])) sh(pa(a, 0), shapes);
    else if (f == "turn") rotate(a1(a)) sh(pa(a, 0), shapes);
    else if (f == "mirror") { w = idn(na(a, "across")); at = nv(a, "at", 0);
      if (w == "y") translate([2 * at, 0]) mirror([1, 0]) sh(pa(a, 0), shapes); else translate([0, 2 * at]) mirror([0, 1]) sh(pa(a, 0), shapes); }
    else if (f == "offset") { d = a1(a); if (d >= 0) offset(r = d, $fn = seg(d)) sh(pa(a, 0), shapes); else offset(r = d, $fn = seg(d)) sh(pa(a, 0), shapes); }
    else if (f == "repeat") for (p = pts2(kv(a, "at", concat([["#", shapes]], E), []))) translate(p) sh(pa(a, 0), shapes);
    else if (f == "spin") { c = nv(a, "count", 1); for (i = [0 : c - 1]) rotate(i * nv(a, "step", 360 / c)) sh(pa(a, 0), shapes); }
    else if (f == "text") { al = idn(na(a, "align")); k = wordfit(a); translate(nv(a, "at", [0, 0]) + [0, (1 - k) * nv(a, "height", 5) / 2]) scale(k)
      text(a0(a), size = nv(a, "height", 5) * 0.72 / font_of(a)[2], font = font_of(a)[1], $fn = 48, halign = al == "center" ? "center" : al == "right" ? "right" : "left"); }
  }
}
module rounded(r) { if (r > 0) offset(r = -r, $fn = seg(r)) offset(r = 2 * r, $fn = seg(2 * r)) offset(r = -r, $fn = seg(r)) children(); else children(); }
module poly_eo(L) { pts = [for (q = L) each q]; ofs = [for (i = 0, k = 0; i < len(L); k = k + len(L[i]), i = i + 1) k]; polygon(sn(pts), [for (i = [0 : len(L) - 1]) [for (j = [0 : len(L[i]) - 1]) ofs[i] + j]]); }

// ---------------------------------------------------------------- outlines as points
// A flat shape as polygons with their +, - and &: ["p", points, box, circle] ["eo", loops] ["+", list] ["-", a, b] ["&", a, b], or ["u"] when it can't be (letters, offset)
function pnode(P, c) = ["p", P, bbp(P), c];
function trp(p, m) = m[0] == "m" ? p + m[1] : m[0] == "r" ? rot2(p, m[1]) : m[1] == "y" ? [2 * m[2] - p[0], p[1]] : [p[0], 2 * m[2] - p[1]];
function trn(c, m) = let(t = c[0]) t == "p" ? pnode([for (p = c[1]) trp(p, m)], is_undef(c[3]) ? undef : [trp(c[3][0], m), c[3][1]]) : t == "eo" ? ["eo", [for (q = c[1]) let(w = [for (p = q) trp(p, m)]) m[0] == "m" || m[0] == "r" ? w : [for (i = [len(w) - 1 : -1 : 0]) w[i]]]]
  : t == "+" ? ["+", [for (x = c[1]) trn(x, m)]] : t == "u" ? c : [t, trn(c[1], m), trn(c[2], m)];
function comp(n, shapes) = let(t = n[0])
  t == "i" ? (let(f = fnd(n[1], shapes)) is_undef(f) ? ["u"] : comp(f[1], shapes))
  : t == "b" ? (let(a = comp(n[2], shapes), b = comp(n[3], shapes)) (a[0] == "u" || b[0] == "u") ? ["u"] : n[1] == "+" ? ["+", [a, b]] : [n[1], a, b])
  : t == "eo" ? n
  : t == "c" ? (let(f = n[1], a = n[2])
      f == "rect" ? pnode(rect_pts(a)) : f == "polygon" ? pnode(rpoly(a0(a), nv(a, "corner", 0))) : f == "ngon" ? pnode(ngon_pts(a)) : f == "gear" ? pnode(gear_pts(a)) : f == "path" ? pnode(path_pts(a)) : f == "slot" ? pnode(slot_pts(a))
      : f == "stroke" ? pnode(stroke_pts(a))
      : f == "circle" ? (let(c = nv(a, "center", [0, 0]), r = has(a, "r") ? nv(a, "r") : nv(a, "d") / 2) pnode(circ_pts(c, r), [c, r]))
      : f == "ellipse" ? (let(c = nv(a, "center", [0, 0]), w = a0(a), h = a1(a), tu = nv(a, "turn", 0), k = seg(max(w, h) / 2)) pnode([for (i = [0 : k - 1]) c + rot2([w / 2 * cos(360 * i / k), h / 2 * sin(360 * i / k)], tu)]))
      : f == "move" ? trn(comp(pa(a, 0), shapes), ["m", nv(a, "by", [0, 0])]) : f == "turn" ? trn(comp(pa(a, 0), shapes), ["r", a1(a)])
      : f == "mirror" ? trn(comp(pa(a, 0), shapes), ["f", idn(na(a, "across")), nv(a, "at", 0)])
      : (f == "repeat" || f == "spin") ? (let(c = comp(pa(a, 0), shapes), k = nv(a, "count", 1)) c[0] == "u" ? c
          : ["+", f == "spin" ? [for (i = [0 : 1 : k - 1]) trn(c, ["r", i * nv(a, "step", 360 / k)])] : [for (p = pts2(kv(a, "at", concat([["#", shapes]], E), []))) trn(c, ["m", p])]])
      : ["u"])
  : ["u"];
function inpoly(P, p) = len([for (i = [0 : len(P) - 1]) let(a = P[i], b = P[i == 0 ? len(P) - 1 : i - 1]) if ((a[1] > p[1]) != (b[1] > p[1]) && p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]) 1]) % 2 == 1;
function memb(c, p) = let(t = c[0]) t == "p" ? (p[0] >= c[2][0][0] && p[1] >= c[2][0][1] && p[0] <= c[2][1][0] && p[1] <= c[2][1][1] && inpoly(c[1], p))
  : t == "eo" ? len([for (q = c[1]) if (inpoly(q, p)) 1]) % 2 == 1 : t == "+" ? len([for (x = c[1]) if (memb(x, p)) 1]) > 0 : t == "-" ? memb(c[1], p) && !memb(c[2], p) : memb(c[1], p) && memb(c[2], p);
function polys(c) = let(t = c[0]) t == "p" ? [c[1]] : t == "eo" ? c[1] : t == "+" ? [for (x = c[1]) each polys(x)] : concat(polys(c[1]), polys(c[2]));
function area2(P) = let(v = [for (i = [0 : len(P) - 1]) let(a = P[i], b = P[(i + 1) % len(P)]) a[0] * b[1] - a[1] * b[0]]) v * [for (x = v) 1];
function tidy(P0) = let(n0 = len(P0), P = [for (i = [0 : n0 - 1]) if (norm(P0[i] - P0[(i + n0 - 1) % n0]) > 1e-4) P0[i]], n = len(P))
  [for (i = [0 : n - 1]) let(a = P[(i + n - 1) % n], b = P[(i + 1) % n], c = P[i], d1 = u2(c - a), d2 = u2(b - c)) if (abs(cross(d1, d2)) > 1e-4 || d1 * d2 < 0) c];
// the outline as loops with the inside on the left, or undef
function loops(c) = c[0] == "u" ? undef : c[0] == "eo" ? [for (P = c[1]) tidy(P)] : c[0] == "p" ? [tidy(area2(c[1]) < 0 ? [for (i = [len(c[1]) - 1 : -1 : 0]) c[1][i]] : c[1])]
  : let(Q = polys(c), G = [for (P = Q) [for (i = [0 : len(P) - 1]) let(a = P[i], b = P[(i + 1) % len(P)]) if (norm(b - a) > 1e-4) [a, b, min(a[0], b[0]) - 1e-4, max(a[0], b[0]) + 1e-4, min(a[1], b[1]) - 1e-4, max(a[1], b[1]) + 1e-4]]],
      B = [for (P = Q) let(b = bbp(P)) [undef, undef, b[0][0] - 1e-4, b[1][0] + 1e-4, b[0][1] - 1e-4, b[1][1] + 1e-4]], count = len([for (g = G) each g]))
    (count == 0 || count > EDGEMAX) ? undef : let(
      R8 = [for (g = G) runs8(g)],
      pcs0 = [for (k = [0 : len(G) - 1]) let(E = G[k], n = len(E), mine = [for (j = [0 : len(G) - 1]) if (overlap(B[k], B[j])) j],
          X = [for (e = R8[k]) let(near = [for (j = mine) if (overlap(e, B[j])) for (f = R8[j]) if (overlap(e, f)) for (h = [f[0] : f[1]]) if (overlap(e, G[j][h])) [G[j][h], j == k ? h : -9]])
            for (i = [e[0] : e[1]]) let(g = E[i]) crossings(g, [for (q = near) if (overlap(g, q[0])) [q[0], q[1] == i || q[1] == (i + 1) % n || q[1] == (i + n - 1) % n]])])
        each [for (i = 0, W = n > 0 ? edgepieces(c, E[0], X[0], undef) : undef; i < n; i = i + 1, W = i < n ? edgepieces(c, E[i], X[i], X[i - 1][2] || X[i - 1][3] ? undef : W[1]) : undef) each W[0]]],
      pcs = onceonly(pcs0), nxt = linked(pcs))
    len(pcs) == 0 ? undef : !isin(undef, nxt) ? [for (l = loopw(pcs, nxt, [for (i = [0 : len(pcs) - 1]) i])) if (len(l) > 2) tidy(l)]
    // where two sides all but touch (a line that runs into a curve) a scrap can be left over: look closer, and take the result only when it links up one to one
    : let(p2 = onceonly([for (q = pcs0) let(d = q[1] - q[0], l = norm(d), v = [-d[1], d[0]] / l * 2e-6, m = (q[0] + q[1]) / 2) if (l > 5e-4 && memb(c, m + v) && !memb(c, m - v)) q]), n2 = linked(p2))
      len(p2) == 0 || isin(undef, n2) || uniq(qs(n2)) != [for (i = [0 : len(p2) - 1]) i] ? undef : [for (l = loopw(p2, n2, [for (i = [0 : len(p2) - 1]) i])) if (len(l) > 2) tidy(l)];
// pieces that lie on each other come from edges that run along one another
function onceonly(pcs0) = [for (i = [0 : 1 : len(pcs0) - 1]) if (!pcs0[i][2] || len([for (j = [0 : 1 : i - 1]) if (pcs0[j][2] && norm(pcs0[j][0] - pcs0[i][0]) + norm(pcs0[j][1] - pcs0[i][1]) < 1e-3) 1]) == 0) pcs0[i]];
// the piece that goes on from the end of each one
function linked(pcs) = let(m = len(pcs)) [for (i = [0 : 1 : m - 1]) let(e = pcs[i][1], x0 = e[0] - 1e-3, x1 = e[0] + 1e-3) (i + 1 < m && norm(pcs[i + 1][0] - e) < 1e-3) ? i + 1 : (i > 0 && norm(pcs[i - 1][0] - e) < 1e-3) ? i - 1
        : [for (j = [0 : m - 1]) if (pcs[j][0][0] > x0 && pcs[j][0][0] < x1 && norm(pcs[j][0] - e) < 1e-3) j][0]];
// eight edges in a row lie close together, so whole rows are passed over by the box around them: [first, last, box]
function runs8(E) = len(E) == 0 ? [] : [for (i = [0 : 8 : len(E) - 1]) let(z = min(i + 7, len(E) - 1), Q = [for (k = [i : z]) E[k]]) [i, z, min([for (q = Q) q[2]]), max([for (q = Q) q[3]]), min([for (q = Q) q[4]]), max([for (q = Q) q[5]])]];
function overlap(g, h) = h[2] <= g[3] && h[3] >= g[2] && h[4] <= g[5] && h[5] >= g[4];
// where an edge is crossed: [parts of its length, crossed at its start, at its end, does another edge run along it]. H: [edge, is it a neighbour on the same outline]
function crossings(g, H) = let(a = g[0], d = g[1] - a, L = norm(d), T = [for (q = H) let(h = q[0], r = h[1] - h[0], den = cross(d, r), w = h[0] - a)
      if (h != g) each abs(den) > 1e-7 * L * norm(r) ? (let(t = cross(w, r) / den, u = cross(w, d) / den) (t > -1e-5 && t < 1 + 1e-5 && u > -1e-5 && u < 1 + 1e-5) ? [[t, 0, q[1]]] : [])
        : abs(cross(d, w)) < 1e-4 * L ? [for (t = [w * d / L / L, (h[1] - a) * d / L / L]) [t, q[1] ? 0 : 1, q[1]]] : []])
  [uniq2(qs(concat([0, 1], [for (t = T) if (t[0] > 0 && t[0] < 1) t[0]])), L), len([for (t = T) if (!t[2] && abs(t[0]) < 2e-5) 1]) > 0, len([for (t = T) if (!t[2] && abs(t[0] - 1) < 2e-5) 1]) > 0, len([for (t = T) if (t[1] == 1) 1]) > 0];
function uniq2(t, L) = [for (i = [0 : len(t) - 1]) if (i == 0 || (t[i] - t[i - 1]) * L > 1e-4) t[i]];
// the pieces of one edge that are on the outline, inside on the left, and whether its last piece has [inside on its left, on its right].
// was: the same for the edge before it, when nothing crosses between them, so that most edges need no test at all
function edgepieces(c, g, x, was) = let(a = g[0], d = g[1] - a, nn = [-d[1], d[0]] / norm(d) * 2e-4, ts = x[0], n = len(ts) - 1,
    S = [for (i = [0 : 1 : n - 1]) (i == 0 && !is_undef(was) && !x[1] && !x[3]) ? was : let(m = a + d * (ts[i] + ts[i + 1]) / 2) [memb(c, m + nn), memb(c, m - nn)]])
  [[for (i = [0 : 1 : n - 1]) if (S[i][0] != S[i][1]) let(p = a + d * ts[i], q = a + d * ts[i + 1]) S[i][0] ? [p, q, x[3]] : [q, p, x[3]]], S[n - 1]];
function loopw(pcs, nxt, left, acc = []) = len(left) == 0 ? acc : let(s = left[0], w = [for (i = s, k = 0; (k == 0 || i != s) && k <= len(pcs); k = k + 1, i = nxt[i]) i])
  loopw(pcs, nxt, let(at = search(left, w)) [for (i = [0 : 1 : len(left) - 1]) if (at[i] == []) left[i]], concat(acc, [[for (i = w) pcs[i][0]]]));
// a corner as [turn > 0 for one that points out, length of the edge after it, is it sharp]
function corners(P) = let(n = len(P)) [for (i = [0 : n - 1]) let(d1 = u2(P[i] - P[(i + n - 1) % n]), d2 = u2(P[(i + 1) % n] - P[i]), x = cross(d1, d2)) [x, norm(P[(i + 1) % n] - P[i]), abs(x) > SHARP || d1 * d2 < 0]];
// Rounds every corner of an outline, also where a side is a curve: the circle that touches both sides has its centre where the two sides, each
// moved over by r, cross. A loop of the outline comes back with the arcs in it, or undef when a circle doesn't fit between its neighbours.
function moveover(W, g) = let(n = len(W), N = [for (i = [0 : 1 : n - 2]) let(d = u2(W[i + 1] - W[i])) [-d[1], d[0]]]) [for (i = [0 : n - 1]) W[i] + g * (i == 0 ? N[0] : i == n - 1 ? N[n - 2] : (N[i - 1] + N[i]) / (1 + N[i - 1] * N[i]))];
function firstcross(A, B) = let(H = [for (j = [0 : 1 : len(A) - 2]) let(a = A[j], d = A[j + 1] - a, x0 = min(a[0], A[j + 1][0]) - 1e-6, x1 = max(a[0], A[j + 1][0]) + 1e-6, y0 = min(a[1], A[j + 1][1]) - 1e-6, y1 = max(a[1], A[j + 1][1]) + 1e-6)
    for (k = [0 : 1 : len(B) - 2]) let(b = B[k], c = B[k + 1]) if (max(b[0], c[0]) >= x0 && min(b[0], c[0]) <= x1 && max(b[1], c[1]) >= y0 && min(b[1], c[1]) <= y1)
      let(e = c - b, den = cross(d, e)) if (abs(den) > 1e-9) let(t = cross(b - a, e) / den, u = cross(b - a, d) / den) if (t > -1e-6 && t < 1 + 1e-6 && u > -1e-6 && u < 1 + 1e-6) [j + k, j + t, k + u, a + d * t]], m = min([for (h = H) h[0]]))
  len(H) == 0 ? undef : [for (h = H) if (h[0] == m) h][0];
function foot(q, a, b) = a + (b - a) * max(0, min(1, (q - a) * (b - a) / ((b - a) * (b - a))));
function roundloop_pts(P, V, r) = let(n = len(P), S = [for (i = [0 : n - 1]) if (V[i][2]) i], m = len(S)) m == 0 ? P
  : let(T = [for (c = [0 : m - 1]) let(i = S[c], nx = c == m - 1 ? S[0] + n : S[c + 1], pv = c == 0 ? S[m - 1] - n : S[c - 1], g = V[i][0] > 0 ? r : -r,
        F = [for (j = [i : min(nx, i + 90)]) P[j % n]], B = [for (j = [i : -1 : max(pv, i - 90)]) P[(j + n) % n]], x = firstcross(moveover(B, -g), moveover(F, g)))
        is_undef(x) ? undef : let(jb = min(len(B) - 2, floor(x[1])), jf = min(len(F) - 2, floor(x[2])), o = x[3], a = foot(o, B[jb], B[jb + 1]), b = foot(o, F[jf], F[jf + 1]),
          pa = i - jb - norm(a - B[jb]) / norm(B[jb + 1] - B[jb]), pb = i + jf + norm(b - F[jf]) / norm(F[jf + 1] - F[jf]),
          w0 = atan2(a[1] - o[1], a[0] - o[0]), dw = atan2(cross(a - o, b - o), (a - o) * (b - o)), k = max(2, ceil(abs(dw) * seg(r) / 360)))
          (dw * g <= 0 || abs(norm(a - o) - r) > 1e-3 * r + 1e-4 || abs(norm(b - o) - r) > 1e-3 * r + 1e-4) ? undef : [pa, pb, [for (h = [0 : k]) h == 0 ? a : h == k ? b : o + r * [cos(w0 + dw * h / k), sin(w0 + dw * h / k)]]]])
    isin(undef, T) || len([for (c = [0 : m - 1]) if (T[c][1] > (c == m - 1 ? T[0][0] + n : T[c + 1][0]) + 1e-6) 1]) > 0 ? undef
    : [for (c = [0 : m - 1]) let(to = c == m - 1 ? T[0][0] + n : T[c + 1][0]) each concat(T[c][2], [for (j = [ceil(T[c][1] + 1e-6) : 1 : floor(to - 1e-6)]) P[j % n]])];
// A step of a hundredth of a millimetre, left where two curves were meant to run into each other, is taken out
function unstep(P) = let(n = len(P), J = [for (i = [0 : n - 1]) let(a = P[(i + n - 1) % n], b = P[i], c = P[(i + 1) % n]) norm(c - b) < 0.02 && (let(d = P[(i + 2) % n], u = u2(b - a), v = u2(c - b), w = u2(d - c)) cross(u, v) * cross(v, w) < 0 && min(abs(cross(u, v)), abs(cross(v, w))) > SHARP && u * w > 0.966)])
  !isin(true, J) || n < 8 ? P : [for (i = [0 : n - 1]) if (!J[(i + n - 1) % n]) J[i] ? (P[i] + P[(i + 1) % n]) / 2 : P[i]];
// round(shape, r), or cut its corners (kind 2). A corner whose sides are too short gets a smaller radius, and thin parts stay, as in the kernel.
function roundnode(tree, r, shapes, kind = 1) = let(c = comp(tree, shapes), L0 = loops(c), L = is_undef(L0) ? undef : [for (P = L0) unstep(P)])
  r <= 0 ? tree : is_undef(L) ? (kind == 1 ? ["rnd0", tree, r] : undef)
  : let(K = [for (P = L) let(n = len(P), V = corners(P), th = [for (i = [0 : n - 1]) V[i][2] ? corner_th(P[i], P[(i + n - 1) % n], P[(i + 1) % n]) : 45],
          want = [for (i = [0 : n - 1]) (!V[i][2] || th[i] < 0.5) ? 0 : kind == 1 ? r / tan(th[i]) : r],
          curv = [for (i = [0 : n - 1]) let(j = (i + 1) % n, h = (i + n - 1) % n) want[i] > 0 && ((!V[j][2] && want[i] > 0.998 * V[i][1]) || (!V[h][2] && want[i] > 0.998 * V[h][1]))],
          fit = [for (i = [0 : n - 1]) let(j = (i + 1) % n, both = want[i] > 0 && want[j] > 0, sum = (curv[i] && !both ? 0 : want[i]) + (curv[j] && !both ? 0 : want[j])) sum > 0.998 * V[i][1] ? 0.998 * V[i][1] / sum : 1])
        [for (i = [0 : n - 1]) [P[i], P[(i + n - 1) % n], P[(i + 1) % n], want[i] * min(fit[i], fit[(i + n - 1) % n]), curv[i], V[i][0] > 0, want[i]]]],
      anyc = len([for (k = K) for (v = k) if (v[4]) 1]) > 0,
      cp = function(v) kind == 1 ? corner_pts(v[0], v[1], v[2], v[3]) : v[3] <= 0 ? [v[0]] : [v[0] + u2(v[1] - v[0]) * v[3], v[0] + u2(v[2] - v[0]) * v[3]])
    !anyc ? ["eo", [for (k = K) [for (v = k) each cp(v)]]]
    : kind == 2 ? undef
    : let(tight = len([for (k = K) for (v = k) if (!v[4] && v[6] > 0 && v[3] < v[6] * 0.9999) 1]) > 0, Z = tight ? [undef] : [for (P = L) roundloop_pts(P, corners(P), r)]) !isin(undef, Z) ? ["eo", Z]
    : ["rnd", tree, [for (k = K) for (v = k) if (!v[4] && v[3] > 0 && !v[5]) let(q = cp(v), o = v[0] - u2(u2(v[1] - v[0]) + u2(v[2] - v[0])) * 0.01) concat([o], q)],
        [for (k = K) for (v = k) if (!v[4] && v[3] > 0 && v[5]) let(q = cp(v), o = v[0] - u2(u2(v[1] - v[0]) + u2(v[2] - v[0])) * 0.01) concat([o], q)],
        [for (k = K) for (v = k) if (v[4]) let(f = min(1, v[3] / v[6]), q = r * f) [v[0], min(3 * q, 1.3 * max(v[6] * f, q * 0.5)), v[5], q]], r];   // two rounds that share a short side both shrink
// offset(shape, d) as points, or undef. Corners open into arcs on the side they move to, as OpenSCAD's own offset(r = d) does.
function offsetnode(tree, d, shapes) = let(L0 = loops(comp(tree, shapes))) (is_undef(L0) || !is_num(d)) ? undef
  : let(L = [for (P = L0) unstep(P)], out = [for (P = L) area2(P) > 0], one = len([for (o = out) if (o) 1]) == 1, fan = d > 0 ? 1 : -1,
      pts = function(P) let(F = facing(P, fan), W = way(F[0], F[1], -d)) is_undef(W) || !wayok(W, P, -d) ? undef : wayat(W, -d),
      A = [for (i = [0 : len(L) - 1]) let(q = pts(L[i])) each !is_undef(q) || d > 0 || !out[i] || !one ? [[out[i], q]] : let(H = pockets(L[i])) [for (k = [0 : len(H) - 1]) [k == 0, pts(H[k])]]])
    !isin(true, out) || (!one && isin(false, out)) || len([for (q = A) if (is_undef(q[1])) 1]) > 0 ? undef
    : let(H = [for (q = A) if (!q[0]) pnode(q[1])], S = ["+", [for (q = A) if (q[0]) pnode(q[1])]], Z = loops(len(H) == 0 ? (len(S[1]) == 1 ? S[1][0] : S) : ["-", S, ["+", H]])) is_undef(Z) ? undef : ["eo", Z];
function prep(n, shapes) = let(t = n[0]) t == "b" ? ["b", n[1], prep(n[2], shapes), prep(n[3], shapes)]
  : (t == "c" && n[1] == "round") ? roundnode(prep(pa(n[2], 0), shapes), a1(n[2]), shapes)
  : (t == "c" && n[1] == "offset") ? (let(q = prep(pa(n[2], 0), shapes), z = EDGED ? offsetnode(q, a1(n[2]), shapes) : undef) is_undef(z) ? ["c", "offset", [["p", q], n[2][1]]] : z)
  : (t == "c" && isin(n[1], ["move", "turn", "mirror", "repeat", "spin"])) ? ["c", n[1], [for (i = [0 : len(n[2]) - 1]) i == 0 ? ["p", prep(n[2][0][1], shapes)] : n[2][i]]] : n;
function prepall(raw, i = 0, acc = []) = i >= len(raw) ? acc : prepall(raw, i + 1, concat(acc, [[raw[i][0], prep(raw[i][1], acc)]]));
function hasnode(n, k) = n[0] == k || (n[0] == "b" && (hasnode(n[2], k) || hasnode(n[3], k))) || (n[0] == "c" && len(n[2]) > 0 && n[2][0][0] == "p" && hasnode(n[2][0][1], k));
// spread(shape, step:, margin:): the points of a grid that lie in a shape
function segdist(p, a, b) = let(d = b - a, t = max(0, min(1, (p - a) * d / (d * d)))) norm(p - a - d * t);
function spread_pts(a, e) = let(sp = fnd("#", e), c = comp(pa(a, 0), is_undef(sp) ? [] : sp[1]), m = kv(a, "margin", e, 0), st = kv(a, "step", e), sg = kv(a, "stagger", e, false),
    L = c[0] == "p" ? [c[1]] : loops(c), bb = bbp([for (l = L) each l]), o = kv(a, "center", e, (bb[0] + bb[1]) / 2), sx = is_list(st) ? st[0] : st, sy = is_list(st) ? st[1] : sg ? st * sqrt(3) / 2 : st)
  (is_undef(L) || !is_num(sx) || !is_num(sy) || has(a, "jitter")) ? undef
  : [for (j = [ceil((bb[0][1] - o[1]) / sy - 1e-6) : 1 : floor((bb[1][1] - o[1]) / sy + 1e-6)]) let(sh = (sg && abs(j) % 2 == 1) ? sx / 2 : 0)
      for (i = [ceil((bb[0][0] - o[0] - sh) / sx - 1e-6) : 1 : floor((bb[1][0] - o[0] - sh) / sx + 1e-6)]) let(p = o + [i * sx + sh, j * sy])
        if (!is_undef(c[3]) ? norm(p - c[3][0]) <= c[3][1] - m + 1e-6 : (memb(c, p) && min([for (l = L) for (k = [0 : len(l) - 1]) segdist(p, l[k], l[(k + 1) % len(l)])]) >= m - 1e-6)) p];
// box around a flat shape: [[x0, y0], [x1, y1]], or undef when it can't be worked out
function bbp(pts) = [[min([for (p = pts) p[0]]), min([for (p = pts) p[1]])], [max([for (p = pts) p[0]]), max([for (p = pts) p[1]])]];
function bbu(a, b) = (is_undef(a) || is_undef(b)) ? undef : [[min(a[0][0], b[0][0]), min(a[0][1], b[0][1])], [max(a[1][0], b[1][0]), max(a[1][1], b[1][1])]];
function bbin(b, a) = b[0][0] > a[0][0] - 1e-6 && b[0][1] > a[0][1] - 1e-6 && b[1][0] < a[1][0] + 1e-6 && b[1][1] < a[1][1] + 1e-6;
function bbc(c) = let(t = c[0]) t == "u" ? undef : t == "p" ? c[2] : t == "eo" ? bbp([for (q = c[1]) each q]) : t == "+" ? bbp([for (x = c[1]) each bbc(x)])
  : let(A = bbc(c[1]), B = bbc(c[2])) (t == "-" && bbin(B, [A[0] + [0.01, 0.01], A[1] - [0.01, 0.01]])) ? A : let(L = loops(c)) is_undef(L) ? A : bbp([for (q = L) each q]);
function bb2(n, shapes) = let(t = n[0])   // the parts of it that have letters or an offset in them
  t == "rnd" || t == "rnd0" ? bb2(n[1], shapes)
  : t == "i" ? bb2(fnd(n[1], shapes)[1], shapes)
  : t == "b" ? (n[1] == "+" ? bbu(bb2(n[2], shapes), bb2(n[3], shapes)) : bb2(n[2], shapes))
  : (t == "c" && n[1] == "offset") ? (let(b = bb2(pa(n[2], 0), shapes), d = a1(n[2])) is_undef(b) ? undef : [b[0] - [d, d], b[1] + [d, d]])
  : (t == "c" && n[1] == "move") ? (let(b = bb2(pa(n[2], 0), shapes), d = nv(n[2], "by", [0, 0])) is_undef(b) ? undef : [b[0] + d, b[1] + d])
  : bbc(comp(n, shapes));
function bbs(i, k = 0, acc) = let(d = SK[i][4]) k >= len(d) ? acc : bbs(i, k + 1, k == 0 ? bb2(d[k][1], SK[i][2]) : bbu(acc, bb2(d[k][1], SK[i][2])));
SB = [for (i = [0 : 1 : len(SK) - 1]) len(SK[i][6]) > 0 ? undef : bbs(i)];
function skbb(i) = SB[i];
function sktree(i) = let(d = SK[i][4]) len(d) == 1 ? d[0][1] : sumtree(d, len(d) - 1);
function sumtree(d, k) = k == 0 ? d[0][1] : ["b", "+", sumtree(d, k - 1), d[k][1]];
// Every sketch as polygons, and as loops, worked out once: rounding asks for them again and again. The loops cost most, so only a part with
// rounded or beveled edges has them made up front.
COMPS = [for (i = [0 : 1 : len(SK) - 1]) len(SK[i][6]) > 0 ? ["u"] : comp(sktree(i), SK[i][2])];
LOOPS = [for (c = COMPS) EDGED ? loops(c) : undef];
function sk_loops(i) = EDGED ? LOOPS[i] : loops(COMPS[i]);
// "far away": well past anything the part names, since some parts are metres long
function nmax(n) = let(t = n[0]) t == "n" ? abs(n[1]) : t == "b" ? max(nmax(n[2]), nmax(n[3])) : t == "neg" ? nmax(n[1]) : t == "l" ? max(concat([0], [for (x = n[1]) nmax(x)]))
  : (t == "c" || t == "m") ? max(concat([0], [for (x = n[t == "c" ? 2 : 3]) nmax(x[0] == "p" ? x[1] : x[2])])) : 0;
BIG = max(concat([2000], [for (s = S) if (is_list(s[2])) 3 * nmax(s[2])], [for (o = OVS) 3 * nmax(o[1])], [for (e = E) if (is_num(e[1])) 3 * abs(e[1])], [for (b = SB) if (!is_undef(b)) 3 * max(norm(b[0]), norm(b[1]))]));
EPS = 0.005 * max(1, BIG / 6000);   // how far a cut starts above the face it is made in

// ---------------------------------------------------------------- planes and faces. A frame is [origin, x, y, out]
function pl(nm, off) = nm == "xy" ? [[0, 0, off], [1, 0, 0], [0, 1, 0], [0, 0, 1]] : nm == "xz" ? [[0, -off, 0], [1, 0, 0], [0, 0, 1], [0, -1, 0]]
  : nm == "yz" ? [[off, 0, 0], [0, 1, 0], [0, 0, 1], [1, 0, 0]] : undef;
function planefr(n, recs) = n[0] == "i" ? pl(n[1], 0) : (n[0] == "c" && n[1] == "mid") ? midplane(n, recs) : (n[0] == "c" && n[1] == "place") ? mkplace(n, recs)
  : n[0] == "c" ? pl(n[1], is_undef(pa(n[2], 0)) ? 0 : ev(pa(n[2], 0))) : (n[0] == "d" || n[0] == "m") ? facefr(n, recs) : undef;
function recidx(name, recs, i = 0) = i >= len(recs) ? undef : recs[i][0] == name ? i : recidx(name, recs, i + 1);
// The kernel gives every flat face its directions by the way it looks, and its [0, 0] is the part's origin moved straight onto it (checked on slanted faces too)
function dirframe(n, p) = let(x = abs(n[2]) > 0.99999 ? [1, 0, 0] : u3([-n[1], n[0], 0])) [n * (n * p), x, cross(n, x), n];
DIRS = [["top", [0, 0, 1]], ["bottom", [0, 0, -1]], ["front", [0, -1, 0]], ["back", [0, 1, 0]], ["left", [-1, 0, 0]], ["right", [1, 0, 0]]];
function far(box, n) = let(k = abs(n[0]) > 0.5 ? 0 : abs(n[1]) > 0.5 ? 1 : 2, v = box[n[k] > 0 ? 1 : 0][k]) is_undef(v) ? undef : v * n[k];   // how far a box reaches along +-x, y or z
function facefr(n, recs) = n[0] == "m" ? piecefr(n, recs) : let(i = n[1][0] == "i" ? recidx(n[1][1], recs) : undef, r = is_undef(i) ? undef : recs[i], f = n[2], fr = r[3], dn = r[1] == "add" && r[9][0] == "down", dir = fnd(f, DIRS)[1])
  is_undef(r) ? undef
  : (r[1] == "addv" || r[1] == "cutv") ? (let(e = r[2][2]) is_undef(e) ? undef : f == "start" ? e[0] : f == "end" ? e[1] : is_undef(dir) ? undef : [for (q = e) if (q[3] * dir > 0.9999) q][0])
  : ((f == "floor" || f == "start") && len(r[9]) > 0 && r[9][0] == "shell") ? (r[9][1] < 0 ? dirframe(fr[3], fr[0] + fr[3] * r[4]) : r[9][1] > 0 ? dirframe(-fr[3], fr[0] + fr[3] * r[5]) : undef)
  : (f == "end" || f == "start") ? ((r[1] == "add" && r[2][0] != "pp") ? (((f == "end") != dn) ? dirframe(fr[3], fr[0] + fr[3] * r[5]) : dirframe(-fr[3], fr[0] + fr[3] * r[4])) : undef)
  : (f == "floor" && r[1] == "half") ? (r[4] == 0 ? fr : dirframe(-fr[3], fr[0]))
  : f == "floor" ? ((r[1] == "cut" && r[4] > -BIG / 2) ? dirframe(fr[3], fr[0] + fr[3] * r[4]) : undef)
  : is_undef(dir) ? undef
  : let(w = far(r[10], dir), hs = [for (j = [i + 1 : 1 : len(recs) - 1]) let(h = recs[j]) if (h[1] == "half" && abs(h[3][3] * dir) > 0.999 && (h[4] == 0) == (h[3][3] * dir > 0)) h[3][0] * dir])   // a cut above or below a plane moves the face
    is_undef(w) ? undef : dirframe(dir, dir * min(concat([w], hs)));
// a face named by its piece, block.side(left) or cut.wall(edge[2]), or by a point near it, slot.walls.near([x, y, z])
function piecefr(n, recs) = (n[2] == "near" && n[1][0] == "d" && !isside(n[1][2])) ? (let(f = facefr(n[1], recs), p = ev(pa(n[3], 0))) (is_undef(f) || !is_list(p) || len(p) != 3) ? undef : abs((p - f[0]) * f[3]) < 0.01 ? f : undef)
  : let(sg = pieceseg(n, recs)) is_undef(sg) ? undef : dirframe(sg[2], sg[1]);
// [record, a point on it, the way it looks, start of the side in the sketch, end of it]
function pieceseg(n, recs) = let(b = n[1], nm = b[0] == "i" ? b[1] : (b[0] == "d" && isside(b[2])) ? idn(b[1]) : undef, i = is_undef(nm) ? undef : recidx(nm, recs), r = is_undef(i) ? undef : recs[i])
  (!is_undef(r) && r[1] == "rev" && (n[2] == "side" || n[2] == "wall")) ? (let(k = piecesk(pa(n[3], 0), r)) is_undef(k) ? undef : let(d = u2(k[1] - k[0]), w = [d[1], -d[0]]) abs(w * (r[9][0] == "x" ? [1, 0] : [0, 1])) < 0.9999 ? undef
    : [r, fromsk(r[3], r[9][0] == "x" ? [k[0][0], r[9][1]] : [r[9][1], k[0][1]]), r[3][1] * w[0] + r[3][2] * w[1], k[0], k[1]])
  : (is_undef(r) || !(r[1] == "add" || r[1] == "cut") || r[2][0] != "sk") ? undef
  : n[2] == "near" ? (let(p = ev(pa(n[3], 0)), q = (is_list(p) && len(p) == 3) ? tosk(r[3], p) : undef, L = is_undef(q) ? undef : loops_of(r), g = is_undef(L) ? undef : nearseg(L, q)) is_undef(g) ? undef : segface(r, g[0], g[1]))
  : (n[2] == "side" || n[2] == "wall") ? (let(k = piecesk(pa(n[3], 0), r)) is_undef(k) ? undef : segface(r, k[0], k[1])) : undef;
function tosk(fr, p) = [(p - fr[0]) * fr[1], (p - fr[0]) * fr[2]];
function fromsk(fr, q, t = 0) = fr[0] + fr[1] * q[0] + fr[2] * q[1] + fr[3] * t;
function segface(r, a, b) = let(d = u2(b - a), o = (r[1] == "cut" ? -1 : 1) * (r[3][1] * d[1] - r[3][2] * d[0])) [r, fromsk(r[3], a, r[4] > -BIG / 2 ? r[4] : 0), o, a, b];
// the straight side that a point lies on, or else the one whose middle is nearest. undef when that is a curve
function nearseg(L, q) = let(G = [for (P = L) let(V = corners(P)) for (i = [0 : len(P) - 1]) let(j = (i + 1) % len(P)) [P[i], P[j], segdist(q, P[i], P[j]), norm((P[i] + P[j]) / 2 - q), V[i][2] || V[j][2] || V[i][1] > 4 * min(V[j][1], V[(i + len(P) - 1) % len(P)][1])]],
    on = min([for (g = G) g[2]]), md = min([for (g = G) g[3]]), g = [for (g = G) if (on < 0.01 ? g[2] == on : g[3] == md) g][0]) g[4] ? g : undef;
// left, right, top, bottom or edge[i] of a sketch's one rect, polygon or ngon, as written (before its corners are rounded)
function piecesk(t, r) = let(i = r[2][1], raw = SK[i][5], k = t[0] == "d" ? t[2] : t[0] == "i" ? t[1] : (t[0] == "x" && t[1][0] == "i") ? t[1][1] : (t[0] == "x" && t[1][0] == "d") ? t[1][2] : undef,
    nm = t[0] == "d" ? idn(t[1]) : (t[0] == "x" && t[1][0] == "d") ? idn(t[1][1]) : undef, sh = is_undef(nm) ? (len(raw) == 1 ? raw[0] : undef) : fnd(nm, raw), c = sh[1],
    P = (is_undef(c) || c[0] != "c") ? undef : c[1] == "rect" ? [for (x = [0]) let(a = [for (z = c[2]) if (!(z[0] == "k" && z[1] == "corner")) z]) rect_pts(a)][0] : c[1] == "polygon" ? a0(c[2]) : c[1] == "ngon" ? ngon_pts(c[2]) : undef,
    e = c[1] == "rect" ? [for (q = [["bottom", 0], ["right", 1], ["top", 2], ["left", 3]]) if (q[0] == k) q[1]][0] : k == "edge" ? ev(t[2]) : undef)
  (is_undef(P) || !is_num(e)) ? undef : let(a = P[e], b = P[(e + 1) % len(P)], cc = area2(P) > 0) cc ? [a, b] : [b, a];
// a record's outline in its sketch, inside on the left, or undef
function loops_of(r) = let(p = r[2]) p[0] == "sk" ? sk_loops(p[1]) : p[0] == "t" ? loops(comp(p[1], SK[p[2]][2])) : p[0] == "pp" ? loops(pnode(p[1])) : undef;
function mm3(v, j) = let(x = [for (p = v) p[j]]) [min(x), max(x)];
// box around a feature in the part's axes; an entry is undef where it isn't known
function wbox(fr, a, b, bb) = let(o = fr[0], u = fr[1], v = fr[2], n = fr[3])
  !is_undef(bb) ? (let(P = [for (x = [bb[0][0], bb[1][0]]) for (y = [bb[0][1], bb[1][1]]) for (z = [a, b]) o + u * x + v * y + n * z],
      X = mm3(P, 0), Y = mm3(P, 1), Z = mm3(P, 2)) [[X[0], Y[0], Z[0]], [X[1], Y[1], Z[1]]])
  : (let(P = [o + n * a, o + n * b]) [[for (j = [0 : 2]) abs(n[j]) > 0.999 ? mm3(P, j)[0] : undef], [for (j = [0 : 2]) abs(n[j]) > 0.999 ? mm3(P, j)[1] : undef]]);
function u3(v) = v / norm(v);
function mkplace(n, recs) = (n[0] == "c" && n[1] == "place" && has(n[2], "origin") && has(n[2], "z")) ? (let(a = n[2], o = nv(a, "origin"), z = u3(nv(a, "z")), df = dirframe(z, o))
    !has(a, "x") ? [o, df[1], df[2], z] : let(x0 = nv(a, "x"), x = u3(x0 - z * (x0 * z))) [o, x, cross(z, x), z])
  : (n[0] == "c" && n[1] == "place" && !is_undef(pa(n[2], 0))) ? (let(f = facefr(pa(n[2], 0), recs), q = nv(n[2], "at", [0, 0])) (is_undef(f) || has(n[2], "x")) ? undef : shiftfr(f, q)) : undef;
function shiftfr(f, q) = !is_list(q) ? undef : [len(q) == 3 ? q - f[3] * ((q - f[0]) * f[3]) : f[0] + f[1] * q[0] + f[2] * q[1], f[1], f[2], f[3]];

// ---------------------------------------------------------------- features -> records
// record: [name, kind, profile, frame, a, b, rims, 0, false, extra, box, wedges, stays, past]
//   kind "add" "flare" "cut" "keep" "rev" "revcut" "revkeep" "half"
//   profile ["sk", i] a sketch, ["t", tree, i] a changed outline, ["pp", points], ["c", points, d] round holes, ["k", points, d0, d1] countersinks, ["kk", points, d at the top, d at the bottom] cones
//   rims: [t, way, kind, size, 1 for the floor of a cutter] with kind 1 round, 2 bevel.  wedges: [frame, kind, size, from, to], one straight edge each
//   stays: [from, to, z, way, size], a piece of the outline whose edge stays sharp when the rest of that rim is rounded
//   past: [fillet's name, what the record's profile, rims, wedges and stays were before it], for each fillet or chamfer that changed it
//   extra: ["down"] or [] on add, [axis, at, angle] on rev, [profile, frame] of the foot on flare
function rec(name, kind, prof, fr0, a0, b0, extra, bb) = let(fr = [sn(fr0[0]), sd(fr0[1]), sd(fr0[2]), sd(fr0[3])], a = sn(a0), b = sn(b0)) [name, kind, prof, fr, a, b, [], 0, false, extra, wbox(fr, a, b, bb), [], [], []];
function upd(r, i, v) = [for (j = [0 : len(r) - 1]) j == i ? v : r[j]];
function thread_d(s) = s == "M2" ? 1.6 : s == "M2.5" ? 2.05 : s == "M3" ? 2.5 : s == "M4" ? 3.3 : s == "M5" ? 4.2 : s == "M6" ? 5 : s == "M8" ? 6.8 : s == "M10" ? 8.5 : s == "M12" ? 10.2 : undef;
function pts2(v) = (is_undef(v) || v == []) ? [] : is_list(v[0]) ? v : [v];
function revbb(bb, ax, at) = ax == "x" ? (let(r = max(abs(bb[0][1] - at), abs(bb[1][1] - at))) [[bb[0][0], at - r], [bb[1][0], at + r]])
  : (let(r = max(abs(bb[0][0] - at), abs(bb[1][0] - at))) [[at - r, bb[0][1]], [at + r, bb[1][1]]]);
// at: from(face_a, 20 mm, face_b, 10 mm): the point on the hole's face that is so far in from each of two faces
function frompt(a, hf, recs) = let(fa = facefr(pa(a, 0), recs), fb = facefr(pa(a, 2), recs), da = ev(pa(a, 1)), db = ev(pa(a, 3)))
  (is_undef(hf) || is_undef(fa) || is_undef(fb) || !is_num(da) || !is_num(db)) ? undef
  : let(u = hf[1], v = hf[2], a11 = u * fa[3], a12 = v * fa[3], a21 = u * fb[3], a22 = v * fb[3],
        b1 = -da - (hf[0] - fa[0]) * fa[3], b2 = -db - (hf[0] - fb[0]) * fb[3], det = a11 * a22 - a12 * a21)
    abs(det) < 1e-9 ? undef : [(b1 * a22 - a12 * b2) / det, (a11 * b2 - b1 * a21) / det];
// returns [records to add, warnings, errors]
FKEYS = [["thread", ["pitch", "length", "from", "depth", "angle", "root", "hand"]], ["tube", ["along", "d", "bend", "wall"]], ["sweep", ["along", "bend"]], ["loft", []], ["extrude", ["down", "both", "from", "to", "draft"]], ["shell", ["open", "wall", "except", "inside"]], ["split", ["by", "half"]], ["lip", ["along", "width", "height"]], ["cut", ["depth", "both", "from", "outside", "above", "below", "axis", "at", "angle", "along", "d", "bend", "loft"]], ["revolve", ["axis", "at", "angle"]],
  ["hole", ["at", "d", "depth", "counterbore_d", "counterbore_depth", "countersink_d", "countersink_angle", "thread", "thread_depth", "point", "draft"]], ["rib", ["on", "thickness"]],
  ["mirror", ["across"]], ["repeat", ["count", "by", "at"]], ["spin", ["count", "step", "about"]]];
FACEKEYS = ["open", "except", "along", "from", "hand", "loft", "to", "above", "below", "across", "about", "axis", "on", "by", "inside"];
function fbad(f, a) = let(k = badkeys(f, a, FKEYS)) len(k) > 0 ? k : [for (i = [0 : 1 : len(a) - 1]) let(x = a[i]) if (x[0] == "k" ? !isin(x[1], FACEKEYS) : (i > 0 || f == "rib")) each vbad(x[0] == "p" ? x[1] : x[2])];
INSTEAD = [["sculpt", "sculpt (use plain extrudes and revolves)"], ["import", "import of another file"], ["part", "use of another part's file (type its sizes in as params)"],
  ["fill", "fill (use a revolve for a dome)"], ["thicken", "thicken"], ["flange", "flange (use two extrudes)"], ["draft", "draft"], ["offset", "offset of faces"], ["delete", "delete of faces"]];
function mkfeat(name, f, a, recs, frms) =
  let(s0 = pa(a, 0), si = (!is_undef(s0) && s0[0] == "i") ? skidx(s0[1]) : undef,
      pn = is_undef(si) ? undef : SK[si][1], nf = (!is_undef(pn) && pn[0] == "i") ? fnd(pn[1], frms) : undef,
      fr0 = is_undef(si) ? undef : !is_undef(nf) ? nf[1] : planefr(pn, recs), fr = (is_undef(fr0) || is_undef(SK[si][3])) ? fr0 : shiftfr(fr0, ev(SK[si][3])),
      onface = !is_undef(si) && (SK[si][1][0] == "d" || SK[si][1][0] == "m"),
      bad = is_undef(si) ? [] : SK[si][6], fb = is_undef(fnd(f, FKEYS)) ? [] : fbad(f, a),
      bb = is_undef(si) ? undef : skbb(si))
  isin(f, ["thread", "tube", "sweep", "loft"]) || (f == "cut" && (has(a, "along") || has(a, "loft"))) ? mkbosl(name, f, a, recs, frms)
  : is_undef(fnd(f, FKEYS)) ? [[], [], [str(name, ": can't draw ", is_undef(fnd(f, INSTEAD)) ? str(f, "()") : fnd(f, INSTEAD)[1])]]
  : len(fb) > 0 ? [[], [], [str(name, ": can't use ", fb[0])]]
  : (f == "extrude" || f == "cut" || f == "revolve") && !is_undef(si) && len(bad) > 0 ? [[], [], [str(name, ": can't draw ", bad[0])]]
  : (f == "extrude" || f == "revolve" || (f == "cut" && !is_undef(s0))) && is_undef(si) ? [[], [], [str(name, ": no sketch called ", idn(s0))]]
  : (f == "extrude" || f == "revolve" || (f == "cut" && !is_undef(s0))) && is_undef(fr) ? [[], [], [str(name, ": can't find the face or plane of ", SK[si][0])]]
  : f == "extrude" ? (
      let(tf = has(a, "to") ? facefr(na(a, "to"), recs) : undef, tt = is_undef(tf) ? undef : (tf[0] - fr[0]) * fr[3],
            h = !has(a, "to") ? a1(a) : (is_undef(tf) || !sameaxis(tf, fr) || (tt > 0) == nv(a, "down", false)) ? undef : abs(tt), fo = nv(a, "from", 0), dn = nv(a, "down", false), bo = nv(a, "both", false),
            lo = bo ? -h / 2 : dn ? -fo - h : fo, hi = bo ? h / 2 : dn ? -fo : fo + h)
        is_num(h) ? [[let(q = rec(name, "add", ["sk", si], fr, lo, hi, (dn && !bo) ? ["down"] : [], bb), dr = nv(a, "draft", 0)) dr == 0 ? q : upd(q, 6, bo ? [[0, -1, 3, hi, 0, tan(dr)], [0, 1, 3, -lo, 0, tan(dr)]] : dn ? [[hi, 1, 3, hi - lo, 0, tan(dr)]] : [[lo, -1, 3, hi - lo, 0, tan(dr)]])], [], []] : [[], [], [str(name, has(a, "to") ? ": can't find the flat face it goes to" : ": extrude needs a height")]])
  : f == "revolve" ? (let(ax = idn(na(a, "axis")), at = nv(a, "at", 0), rb = is_undef(bb) ? undef : revbb(bb, ax, at),
        rr = is_undef(rb) ? BIG : ax == "x" ? (rb[1][1] - rb[0][1]) / 2 : (rb[1][0] - rb[0][0]) / 2)
      [[rec(name, "rev", ["sk", si], fr, -rr, rr, [ax, at, nv(a, "angle", 360)], rb)], [], []])
  : f == "cut" ? (
      (has(a, "above") || has(a, "below")) ? (let(up = has(a, "above"), pf = planefr(up ? na(a, "above") : na(a, "below"), recs))
          is_undef(pf) ? [[], [], [str(name, ": can't find that plane")]] : [[rec(name, "half", [], pf, up ? 0 : -BIG, up ? BIG : 0, [], undef)], [], []])
      : has(a, "along") ? (let(P = nv(a, "along"), d = nv(a, "d"))
          (!is_undef(s0) || !is_list(P) || len(P) != 2 || len(P[0]) != 3 || !is_num(d)) ? [[], [], [str(name, ": cut along a line that bends (only two points and d: work)")]]
          : let(z = u3(P[1] - P[0]), df = dirframe(z, P[0])) [[rec(name, "cut", ["c", [[0, 0]], d], [P[0], df[1], df[2], z], 0, norm(P[1] - P[0]), [], undef)], [], []])
      : is_undef(s0) ? [[], [], [str(name, ": cut needs a sketch, or above:, below: or along:")]]
      : has(a, "axis") ? [[rec(name, nv(a, "outside", false) ? "revkeep" : "revcut", ["sk", si], fr, -BIG, BIG, [idn(na(a, "axis")), nv(a, "at", 0), nv(a, "angle", 360)], undef)], [], []]
      : let(d = nv(a, "depth"), fo = nv(a, "from", 0), bo = nv(a, "both", false), out = nv(a, "outside", false),
            lo = is_undef(d) ? -BIG : bo ? -d / 2 : -fo - d, hi = is_undef(d) ? (onface ? EPS : BIG) : bo ? d / 2 : -fo + EPS)
        [[rec(name, out ? "keep" : "cut", ["sk", si], fr, lo, hi, [], undef)], [], []])
  : f == "hole" ? (let(tg = s0, named = tg[0] == "i" ? fnd(tg[1], frms) : undef,
        hf = !is_undef(named) ? named[1] : (tg[0] == "d" || tg[0] == "m") ? facefr(tg, recs) : undef,
        th = has(a, "thread") ? thread_d(nv(a, "thread")) : undef, d = has(a, "d") ? nv(a, "d") : th,
        atn = na(a, "at"), pts0 = (!is_undef(atn) && atn[0] == "c" && atn[1] == "from") ? [frompt(atn[2], hf, recs)] : pts2(nv(a, "at", [0, 0])),
        pts = is_undef(hf) ? pts0 : [for (q = pts0) (is_list(q) && len(q) == 3) ? [(q - hf[0]) * hf[1], (q - hf[0]) * hf[2]] : q],   // a point of the part, moved straight onto the face
        dp = nv(a, "depth"), top = is_undef(named) ? EPS : BIG, pt = nv(a, "point"), dr = nv(a, "draft", 0),
        cbd = nv(a, "counterbore_d"), cbh = nv(a, "counterbore_depth", 0), csd = nv(a, "countersink_d"), csa = nv(a, "countersink_angle", 90))
      is_undef(hf) ? [[], [], [str(name, ": can't find the face for this hole")]]
      : !is_num(d) ? [[], [], [str(name, ": hole needs d or a metric thread size")]]
      : len(pts[0]) != 2 ? [[], [], [str(name, ": hole points need two numbers")]]
      : (dr != 0 && (!is_num(dp) || is_undef(named) == false)) ? [[], [], [str(name, ": hole with draft: needs a depth and a flat face")]]
      : [concat([rec(name, "cut", dr != 0 ? ["kk", pts, d + 2 * dp * tan(dr), d] : ["c", pts, d], hf, is_undef(dp) ? -BIG : -dp, dr != 0 ? 0 : top, [], undef)],
          (is_num(pt) && is_num(dp)) ? [rec(str(name, "#pt"), "cut", ["kk", pts, d, 0], hf, -dp - d / 2 / tan(pt / 2), -dp + 0.001, [], undef)] : [],
          is_num(cbd) ? [rec(str(name, "#cb"), "cut", ["c", pts, cbd], hf, -cbh, top, [], undef)] : [],
          is_num(csd) ? [rec(str(name, "#cs"), "cut", ["k", pts, csd, d], hf, -(csd - d) / 2 / tan(csa / 2), EPS, [], undef)] : []),
        has(a, "thread") ? [str(name, ": thread drawn as a plain ", d, " mm hole")] : [], []])
  : f == "shell" ? mkshell(name, a, recs)
  : f == "split" ? mksplit(name, a, recs)
  : f == "lip" ? mklip(name, a, recs)
  : f == "rib" ? mkrib(name, a, recs)
  : [[], [], [str(name, ": can't draw ", f)]];

// A wall of one thickness, open at the faces that are named. solid: extrudes along one line, each standing on the one before (a box with a neck).
// The hollow is drawn as cuts: each solid's outline moved in by the wall, and through a neck as far as both outlines allow.
function mkshell(name, a, recs) = let(w = nv(a, "wall"), on = na(a, "open"), n = len(recs), r = recs[0], O = is_undef(on) ? [] : esum(on), F = [for (o = O) (o[0] == "d" || o[0] == "m") ? facefr(o, recs) : undef], exn = na(a, "except"),
    plain = len([for (q = recs) if (q[1] != "add" || len(q[11]) > 0 || len([for (m = q[6]) if (m[2] == 3) 1]) > 0 || !sameaxis(q[3], r[3]) || !(q[2][0] == "sk" || q[2][0] == "t")) 1]) == 0)
  (n == 0 || !plain) ? fail(name, n == 1 && r[1] == "add" && len(r[6]) > 0 && len(r[11]) == 0 ? "shell of a drafted extrude" : "shell works right after an extrude, or a stack of them, before anything is cut (or cut the inside out with its own sketch)")
  : !is_num(w) ? fail(name, "shell needs a wall") : isin(undef, F) ? fail(name, "can't find a face that shell leaves open")
  : let(ax = r[3][3], at = function(q, e) (q[3][0] - r[3][0]) * ax + (q[3][3] * ax) * q[e], S = [for (q = recs) [min(at(q, 4), at(q, 5)), max(at(q, 4), at(q, 5)), q]],
        up = n == 1 || S[1][0] > S[0][0], T = up ? S : [for (i = [n - 1 : -1 : 0]) S[i]], lo = T[0][0], hi = T[n - 1][1],
        E = [for (f = F) abs(f[3] * ax) > 0.9999 ? (let(z = (f[0] - r[3][0]) * ax) (f[3] * ax < 0 && abs(z - lo) < 0.01) ? -1 : (f[3] * ax > 0 && abs(z - hi) < 0.01) ? 1 : undef) : 0],
        X = is_undef(exn) ? [] : exn[0] != "l" ? undef : [for (x = exn[1]) x[0] == "l" && len(x[1]) == 2 ? (let(g = facefr(x[1][0], recs)) (is_undef(g) || abs(g[3] * ax) < 0.9999) ? undef : let(z = (g[0] - r[3][0]) * ax) abs(z - lo) < 0.01 && g[3] * ax < 0 ? [-1, ev(x[1][1])] : abs(z - hi) < 0.01 && g[3] * ax > 0 ? [1, ev(x[1][1])] : undef) : undef],
        sides = [for (i = [0 : 1 : len(F) - 1]) if (E[i] == 0) F[i]], strips = len(sides) == 0 ? [] : n > 1 ? undef : openstrips(r, sides, w), rim = len([for (q = recs) if (len(q[6]) > 0) 1]) > 0)
  len([for (i = [0 : 1 : n - 2]) if (abs(T[i][1] - T[i + 1][0]) > 0.01) 1]) > 0 || (n > 1 && rim) ? fail(name, "shell of a stack works only where each extrude stands flat on the one before, with no rounded edges yet")
  : n > 1 && !is_undef(na(a, "inside")) ? fail(name, "shell of a stack with inside:") : isin(undef, E) ? fail(name, "shell can leave open only the two ends and flat sides") : (is_undef(X) || isin(undef, X)) ? fail(name, "shell except: works only for the closed ends")
  : is_undef(strips) || len([for (q = strips) if (isin(undef, q)) 1]) > 0 ? fail(name, "shell can't leave that side open, or its corners are rounded less than the wall is thick")
  : let(wall = function(e) let(k = [for (x = X) if (x[0] == e) x[1]]) len(k) > 0 ? k[0] : w, z0 = isin(-1, E) ? lo - EPS : lo + wall(-1), z1 = isin(1, E) ? hi + EPS : hi - wall(1),
        // a rounded edge at a closed end is followed on the inside
        rims = n > 1 ? [] : [for (m = r[6]) let(e = m[1] * (r[3][3] * ax)) if (!isin(e, E)) let(q = m[2] == 1 ? m[3] - w : m[3] - 0.5858 * w) if (q > 0.01) [e < 0 ? z0 : z1, m[1], m[2], q, 1]],
        fr = r[3], round = idn(na(a, "inside")) == "round", bent = !round && len([for (q = recs) if (bentin(q)) 1]) > 0, soft = round || bent, one = n > 1 || isin(-1, E) == isin(1, E) ? 0 : isin(1, E) ? -1 : 1)
    (len(rims) > 0 && (len(strips) > 0 || len([for (x = X) if (abs(x[1] - w) > 1e-6) 1]) > 0)) ? fail(name, "shell except: or an open side beside a rounded edge")
    : len([for (q = recs) for (m = q[6]) if (isin(m[1] * (q[3][3] * ax), E)) 1]) > 0 ? fail(name, "shell with a rounded edge round an open end: round that edge after the shell")
    : z1 - z0 < 0.01 ? fail(name, "shell leaves no room inside")
    : [[for (i = [0 : n - 1]) let(a0 = i == 0 ? z0 : T[i][0] + w, b0 = i == n - 1 ? z1 : T[i][1] - w) if (b0 > a0) upd(rec(i == 0 ? name : str(name, "#", i), "cut", ["in", T[i][2][2], w, strips, soft], fr, a0, b0, ["shell", one, w], undef), 6, rims),
        for (i = [0 : 1 : n - 2]) rec(str(name, "#n", i), "cut", ["both", ["in", T[i][2][2], w, [], soft], ["in", T[i + 1][2][2], w, [], soft]], fr, max(z0, T[i][1] - w) - 0.001, min(z1, T[i + 1][0] + w) + 0.001, ["shell", 0, w], undef)],
      bent ? [str(name, ": behind an inside corner beside a curve the hollow is round here, and may be sharp in 3D Builds. Add inside: round to the shell for the same shape in both")] : [], []];
// has it an inside corner where one of the two sides is a curve? The kernel makes the hollow sharp behind it, or round where that doesn't build
function bentin(r) = let(L = loops_of(r)) is_undef(L) || len([for (P = L) let(n = len(P), V = corners(P), curve = function(k, on, next) !V[k][2] && abs(V[k][0]) > 1e-3 && V[on][1] < 1.5 * V[next][1])
  for (i = [0 : n - 1]) if (V[i][2] && V[i][0] < 0 && (curve((i + 1) % n, i, (i + 1) % n) || curve((i + n - 1) % n, (i + n - 1) % n, (i + n - 2) % n))) 1]) > 0;
// the way out through each open side: from the inside of the wall to beyond the face. Beside a sharp corner it is as wide as the hollow, beside a curve as wide as the face
function openstrips(r, sides, w) = let(L = loops_of(r)) is_undef(L) ? undef : let(
    G = [for (P = L) let(n = len(P)) [for (i = [0 : n - 1]) let(f = segface(r, P[i], P[(i + 1) % n])) len([for (g = sides) if (f[2] * g[3] > 0.9999 && abs((fromsk(r[3], P[i], 0) - g[0]) * g[3]) < 0.01) 1]) > 0]],
    cross2 = function(p, d, q, e) p + d * (cross(q - p, e) / cross(d, e)))
  len([for (g = G) each [for (x = g) if (x) 1]]) < len(sides) ? undef : [for (k = [0 : len(L) - 1]) let(P = L[k], n = len(P), V = corners(P)) for (i = [0 : n - 1]) if (G[k][i]) let(a = P[i], b = P[(i + 1) % n], d = u2(b - a), out = [d[1], -d[0]],
      side = function(p, h, sharp, t) !sharp ? (min([for (U = L) for (j = [0 : len(U) - 1]) segdist(p - out * w, U[j], U[(j + 1) % len(U)])]) < w - 0.02 ? [undef] : [p - out * w, p + out]) : let(e = u2(P[(h + 1) % n] - P[h]), o = [e[1], -e[0]], m = p + o * (G[k][h] && V[t][0] > 0 ? 1 : -w))
          V[t][0] < 0 && !G[k][h] ? [cross2(m, e, p - out * w, d), cross2(m, e, p, d), p, p + out] : [cross2(m, e, p - out * w, d), cross2(m, e, p + out, d)],
      A = side(a, (i + n - 1) % n, V[i][2], i), B = side(b, (i + 1) % n, V[(i + 1) % n][2], (i + 1) % n)) concat(A, [for (j = [len(B) - 1 : -1 : 0]) B[j]])];
// Split keeps one side of a plane: half 0 below it, 1 above it
function mksplit(name, a, recs) = let(by = na(a, "by"), pf = is_undef(by) ? undef : planefr(by, recs), h = nv(a, "half", 0)) is_undef(pf) ? fail(name, "can't find that plane")
  : (h != 0 && h != 1) ? fail(name, "split needs half: 0 or 1") : [[rec(name, "half", [], pf, h == 0 ? 0 : -BIG, h == 0 ? BIG : 0, ["split"], undef)], [], []];
// A strip of a flat end of an extrude, raised or cut in: along its sides, or along the hollow of a shell
function mklip(name, a, recs) = let(on = pa(a, 0), al = na(a, "along"), w = nv(a, "width"), h = nv(a, "height"), f = (is_undef(on) || on[0] != "d") ? undef : facefr(on, recs), b = recs[0],
    nm = is_undef(al) ? undef : al[0] == "i" ? al[1] : (al[0] == "d" && isside(al[2])) ? idn(al[1]) : undef, k = is_undef(nm) ? undef : recidx(nm, recs), c = is_undef(k) ? undef : recs[k], inner = !is_undef(c) && c[9][0] == "shell")
  h == 0 ? [[], [], []] : (!is_num(w) || !is_num(h)) ? fail(name, "lip needs a width and a height") : (is_undef(f) || !sameaxis(f, b[3])) ? fail(name, "lip works only on a flat end of the first extrude")
  : (is_undef(c) || !(inner || k == 0)) ? fail(name, "lip works only along the sides of the first extrude, or along a shell")
  : len([for (q = recs) if (rkind(q) == 1) 1]) > 1 || !(b[2][0] == "sk" || b[2][0] == "t") || len([for (m = concat([for (q = recs) if (rkind(q) == 1) each concat(q[6], q[11])])) 1]) > 0 || len([for (q = recs) if (len(q[9]) > 0 && q[9][0] == "shell" && q[2][0] == "in" && len(q[2][3]) > 0) 1]) > 0 ? fail(name, "lip on a part with more than one extrude, an open side or rounded edges")
  : len([for (q = recs) if (len(q[9]) > 0 && q[9][0] == "shell" && w > q[9][2] - 0.01) 1]) > 0 ? fail(name, "a lip as wide as the wall or wider")
  : let(bb = skbb(b[2][0] == "sk" ? b[2][1] : b[2][2]), box = wbox(b[3], (f[0] - b[3][0]) * b[3][3] - abs(h), (f[0] - b[3][0]) * b[3][3] + abs(h), bb),
        z = (f[0] - b[3][0]) * b[3][3], way = f[3] * b[3][3] > 0 ? 1 : -1, wl = inner ? c[9][2] : 0, g = h > 0 ? 0 : 0.02,   // a groove goes a hair past the wall, or a film is left
        P = ["ring", b[2], inner ? wl - w : -g, inner ? wl + g : w, inner && c[2][4]],
        other = [for (q = recs) if (q[0] != b[0] && !(len(q[9]) > 0 && (q[9][0] == "shell" || q[9][0] == "split" || q[9][0] == "lip")) && (is_undef(truebox(q)) || boxmeet(truebox(q), box))) 1])
    len(other) > 0 ? fail(name, "lip on a face that another feature reaches")
    : h > 0 ? [[rec(name, "add", P, b[3], way > 0 ? z - 0.001 : z - h, way > 0 ? z + h : z + 0.001, ["lip"], bb)], [], []]
    : [[rec(name, "cut", P, b[3], way > 0 ? z + h : z - EPS, way > 0 ? z + EPS : z - h, ["lip"], undef)], [], []];
// ---------------------------------------------------------------- threads, tubes, sweeps and lofts, on BOSL2
// BOSL2 (BSD-2, on MakerWorld as 2.0.716) does the helix, the bends and the skins. The rules that make them equal to 3D Builds were
// measured on its kernel: thread form, helix start, which corner of an outline meets which, how a smooth loft or spline runs.
WORLD = [[0, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1]];
// ends: [a point on the first end, its way out, a point on the last end, its way out]
function solidrec(name, cut, vnfs, ends) = [rec(name, cut ? "cutv" : "addv", ["v", vnfs, is_undef(ends) ? undef : [dirframe(sd(u3(ends[1])), ends[0]), dirframe(sd(u3(ends[3])), ends[2])]], WORLD, 0, 0, [], undef)];
function fail(name, why) = [[], [], [str(name, ": ", why)]];
function csum(v, i = 0, acc = [0]) = i >= len(v) ? acc : csum(v, i + 1, concat(acc, [acc[i] + v[i]]));
// weights that carry sections at t to the place x: a line, a parabola or a cubic through all of them; a not-a-knot cubic from five on
function wbasis(t) = len(t) <= 4 ? [] : let(n = len(t)) [for (i = [0 : n - 1]) let(y = [for (j = [0 : n - 1]) i == j ? 1 : 0]) [y, splm(t, y, false)]];   // solved once per loft
function wts(t, x, wb) = let(n = len(t)) n <= 4 ? [for (i = [0 : n - 1]) prodl([for (j = [0 : n - 1]) if (j != i) (x - t[j]) / (t[i] - t[j])])]
  : [for (b = wb) spleval(t, b[0], b[1], x)];
function prodl(v, i = 0, a = 1) = i >= len(v) ? a : prodl(v, i + 1, a * v[i]);
// second derivatives of the cubic spline through (t, y); natural ends, or not-a-knot
function splm(t, y, nat) = let(n = len(t), h = [for (i = [0 : n - 2]) t[i + 1] - t[i]],
    A = [for (i = [0 : n - 1]) [for (j = [0 : n - 1]) i == 0 ? (nat ? (j == 0 ? 1 : 0) : j == 0 ? h[1] : j == 1 ? -h[0] - h[1] : j == 2 ? h[0] : 0)
        : i == n - 1 ? (nat ? (j == n - 1 ? 1 : 0) : j == n - 1 ? h[n - 3] : j == n - 2 ? -h[n - 2] - h[n - 3] : j == n - 3 ? h[n - 2] : 0)
        : j == i - 1 ? h[i - 1] : j == i ? 2 * (h[i - 1] + h[i]) : j == i + 1 ? h[i] : 0]],
    b = [for (i = [0 : n - 1]) (i == 0 || i == n - 1) ? y[0] * 0 : 6 * ((y[i + 1] - y[i]) / h[i] - (y[i] - y[i - 1]) / h[i - 1])]) linear_solve(A, b);
function spleval(t, y, m, x) = let(k = max(concat([0], [for (i = [0 : len(t) - 2]) if (x >= t[i]) i])), h = t[k + 1] - t[k], a = (t[k + 1] - x) / h, b = 1 - a)
  a * y[k] + b * y[k + 1] + ((a * a * a - a) * m[k] + (b * b * b - b) * m[k + 1]) * h * h / 6;
function splval(t, y, x, nat) = spleval(t, y, splm(t, y, nat), x);
// a smooth curve through points. In space: natural ends, by distance. In a sketch: not-a-knot, by the root of the distance
function smooth_pts(P, flat, per = 18) = len(P) < 3 ? P : let(s = [for (i = [0 : len(P) - 2]) norm(P[i + 1] - P[i])], t = csum(flat ? [for (x = s) sqrt(x)] : s), n = len(P))
  (flat && n == 3) ? [for (i = [0 : 2 * per]) let(x = t[2] * i / 2 / per, w = wts(t, x, [])) w[0] * P[0] + w[1] * P[1] + w[2] * P[2]]
  : let(m = splm(t, P, !flat || n < 4)) [for (i = [0 : n - 2]) for (k = [0 : per - 1]) spleval(t, P, m, t[i] + (t[i + 1] - t[i]) * k / per), P[n - 1]];
// carry a ring of points along a path, square to it: at each corner the ring is slid onto the plane that halves the turn
function along(ring, path, i = 1, acc) = let(acc = is_undef(acc) ? [ring] : acc) i >= len(path) ? acc
  : let(d = u3(path[i] - path[i - 1]), d2 = i < len(path) - 1 ? u3(path[i + 1] - path[i]) : d, n = u3(d + d2))
    along(ring, path, i + 1, concat(acc, [[for (q = acc[i - 1]) q + d * (((path[i] - q) * n) / (d * n))]]));
// sides for a wire: a long one has many rings, so no more than keep it within 0.006 mm of round
function wireseg(r) = 4 * ceil(max(32, min(seg(r), 180 / acos(1 - 0.006 / max(abs(r), 0.1)))) / 4);
function ringat(p, d, r) = let(f = dirframe(d, p), k = wireseg(r)) [for (i = [0 : k - 1]) p + r * (cos(360 * i / k) * f[1] + sin(360 * i / k) * f[2])];
function closedpath(P) = norm(P[0] - P[len(P) - 1]) < 1e-6;
function around(ring, P) = let(n = len(P), d = u3(P[1] - P[0]), m = u3(u3(P[n - 1] - P[n - 2]) + d), rows = along([for (q = ring) q + d * (((P[0] - q) * m) / (d * m))], [for (i = [0 : n - 2]) P[i]]), f = P[n - 1] - P[n - 2], e = u3(f))
  tubed([for (i = [0 : n - 2]) i < n - 2 ? rows[i] : let(d1 = u3(P[n - 2] - P[n - 3]), k = u3(d1 + e)) [for (q = rows[n - 3]) q + d1 * (((P[n - 2] - q) * k) / (d1 * k))]], true);
function carried(ring, P) = closedpath(P) ? around(ring, P) : skinned(along(ring, P));
function skinned(rows) = tubed(rows, false);
// A skin over rings of points, each quad split along its shorter diagonal. (BOSL2's vnf_vertex_array gives the same skin, but takes three times as long.)
// round: the last ring joins the first, otherwise both ends get a flat cap. Its faces look out when the first ring turns left about the way it goes.
function ringturn(r) = let(v = [for (i = [0 : len(r) - 1]) cross(r[i] - r[0], r[(i + 1) % len(r)] - r[0])]) [for (v = v) 1] * v;
function ringmid(r) = [for (q = r) 1] * r / len(r);
function tubed(rows, round) = let(n = len(rows), k = len(rows[0]), P = [for (r = rows) each r], w = ringturn(rows[0]) * (ringmid(rows[1]) - ringmid(rows[0])), m = round ? n - 1 : n - 2,
    tri = [for (i = [0 : 1 : m]) let(u = i * k, v = ((i + 1) % n) * k) for (j = [0 : 1 : k - 1]) let(h = (j + 1) % k, a = u + j, b = v + j, c = v + h, d = u + h, A = P[a], B = P[b], C = P[c], D = P[d])
      each A == D ? (B == C || A == B || A == C ? [] : [[a, b, c]]) : B == C ? (A == B || D == B ? [] : [[a, b, d]])
        : norm(A - C) <= norm(B - D) ? [if (A != B && A != C) [a, b, c], if (C != D && A != C) [a, c, d]] : [if (A != B && B != D) [a, b, d], if (C != D && B != D) [b, c, d]]],
    F = round ? tri : concat(tri, [[for (j = [0 : k - 1]) j], [for (j = [k - 1 : -1 : 0]) (n - 1) * k + j]]))
  [P, w >= 0 ? F : [for (f = F) [for (i = [len(f) - 1 : -1 : 0]) f[i]]]];
function helixpts(a) = let(d = nv(a, "d"), p = nv(a, "pitch"), n = nv(a, "turns")) (!is_num(d) || !is_num(p) || !is_num(n)) ? undef : [d, p, n];
// the axis a helix winds about, as a frame whose x is where a wire starts
function hframe(a, frms) = let(b = na(a, "about"), w = idn(b)) is_undef(b) || w == "z" ? WORLD : w == "x" ? [[0, 0, 0], [0, 1, 0], [0, 0, 1], [1, 0, 0]] : w == "y" ? [[0, 0, 0], [-1, 0, 0], [0, 0, 1], [0, 1, 0]]
  : !is_undef(w) ? fnd(w, frms)[1] : mkplace(b);
function hwalk(fr, g, z) = [fr[0] + fr[3] * z, cos(g) * fr[1] + sin(g) * fr[2], cos(g) * fr[2] - sin(g) * fr[1], fr[3]];
// the path of along:, as points: a list (with its corners bent), a spline, or undef
function pathof(a, d) = let(n = na(a, "along")) (!is_undef(n) && n[0] == "c" && n[1] == "spline") ? (let(P = a0(n[2])) (is_list(P) && len(P) > 2 && norm(P[0] - P[len(P) - 1]) > 0.01) ? smooth_pts(P, false) : undef)
  : (is_undef(n) || n[0] == "c") ? undef : let(P = nv(a, "along"), b = nv(a, "bend")) (!is_list(P) || len(P) < 2 || len(P[0]) != 3) ? undef : len(P) == 2 ? P
    : !is_num(b) ? undef : b < 0.001 ? P : closedpath(P) ? undef : round_corners(P, r = b, closed = false, $fn = 72);
function mktube(name, cut, a, frms) = let(d = nv(a, "d"), w = nv(a, "wall"), n = na(a, "along"), hx = !is_undef(n) && n[0] == "c" && n[1] == "helix")
  !is_num(d) ? fail(name, "needs d")
  : hx ? (let(h = helixpts(n[2]), fr = hframe(n[2], frms), s = idn(na(n[2], "hand")) == "left" ? -1 : 1) (is_undef(h) || is_undef(fr) || is_num(w)) ? fail(name, "can't draw this helix (one pitch, one number of turns, no wall:)")
      : let(k = 48, m = ceil(abs(h[2]) * k), r = h[0] / 2, L = h[1] / 360, kk = wireseg(d / 2), cs = [for (j = [0 : kk - 1]) d / 2 * [cos(360 * j / kk), sin(360 * j / kk)]],
          rows = [for (i = [0 : m]) let(g = 360 * h[2] * i / m, f = hwalk(fr, s * g, L * g), tg = u3(s * f[2] * r + f[3] * h[1] / 2 / PI), b = cross(tg, f[1])) let(o = f[0] + f[1] * r) [for (q = cs) o + q[0] * f[1] + q[1] * b]])
        [solidrec(name, cut, [skinned(rows)]), [], []])
  : let(P = pathof(a, d)) is_undef(P) ? fail(name, "can't follow this path (give points with bend:, or a spline)")
  : closedpath(P) ? (is_num(w) ? fail(name, "a closed tube can't have a wall") : [solidrec(name, cut, [around(ringat(P[0], u3(P[1] - P[0]), d / 2), P)]), [], []])
  : let(o = skinned(along(ringat(P[0], u3(P[1] - P[0]), d / 2), P)), e0 = u3(P[1] - P[0]) * 0.02, z = len(P) - 1, e1 = u3(P[z] - P[z - 1]) * 0.02, Q = [for (i = [0 : z]) i == 0 ? P[0] - e0 : i == z ? P[z] + e1 : P[i]])
    [solidrec(name, cut, is_num(w) ? [o, skinned(along(ringat(Q[0], e0 / norm(e0), d / 2 - w), Q))] : [o], [P[0], -e0, P[z], e1]), [], []];
function one_loop(si) = let(L = sk_loops(si)) (is_undef(L) || len(L) != 1) ? undef : L[0];
function skframe(si, recs, frms) = let(pn = SK[si][1], nf = pn[0] == "i" ? fnd(pn[1], frms) : undef, f = !is_undef(nf) ? nf[1] : planefr(pn, recs)) (is_undef(f) || is_undef(SK[si][3])) ? f : shiftfr(f, ev(SK[si][3]));
function mksweep(name, cut, a, recs, frms) = let(s0 = pa(a, 0), si = (!is_undef(s0) && s0[0] == "i") ? skidx(s0[1]) : undef, fr = is_undef(si) ? undef : skframe(si, recs, frms), ok = !is_undef(fr) && len(SK[si][6]) == 0, n = na(a, "along"))
  !ok ? fail(name, len(SK[si][6]) > 0 ? str("can't draw ", SK[si][6][0]) : "can't find the sketch it sweeps")
  : let(L = one_loop(si)) is_undef(L) ? fail(name, "sweeps one outline without holes")
  : let(R0 = [for (q = L) fromsk(fr, q)])
    (n[0] == "c" && n[1] == "helix") ? (let(p = nv(n[2], "pitch"), T = nv(n[2], "turns"), hf = hframe(n[2], frms), s = idn(na(n[2], "hand")) == "left" ? -1 : 1) (!is_num(p) || !is_num(T) || is_undef(hf)) ? fail(name, "can't draw this helix (one pitch, one number of turns)")
      : let(m = ceil(abs(T) * 72), loc = [for (q = R0) [(q - hf[0]) * hf[1], (q - hf[0]) * hf[2], (q - hf[0]) * hf[3]]],
          rows = [for (i = [0 : m]) let(g = 360 * T * i / m, f = hwalk(hf, s * g, p * g / 360)) [for (q = loc) f[0] + f[1] * q[0] + f[2] * q[1] + f[3] * q[2]]])
        [solidrec(name, cut, [skinned(rows)]), [], []])
    : let(P = pathof(a, undef)) is_undef(P) ? fail(name, "can't follow this path (give points with bend:, or a spline)") : [solidrec(name, cut, [carried(R0, P)], closedpath(P) ? undef : [P[0], P[0] - P[1], P[len(P) - 1], P[len(P) - 1] - P[len(P) - 2]]), [], []];
// ---- lofts: an outline as its corners, each with the points that round it, so that corner meets corner whatever the radii
function arc_n(P, A, B, r, k) = let(a = u2(A - P), b = u2(B - P), th = corner_th(P, A, B)) (r <= 0 || th < 0.5 || th > 89.5) ? [for (i = [0 : k]) P]
  : let(c = P + u2(a + b) * r / sin(th), t1 = P + a * r / tan(th), t2 = P + b * r / tan(th), g = atan2(t1[1] - c[1], t1[0] - c[0]), e = ((atan2(t2[1] - c[1], t2[0] - c[0]) - g + 540) % 360) - 180) [for (i = [0 : k]) c + r * [cos(g + e * i / k), sin(g + e * i / k)]];
function vgroups(P, rad, k) = let(n = len(P)) [for (i = [0 : n - 1]) arc_n(P[i], P[(i + n - 1) % n], P[(i + 1) % n], is_list(rad) ? (is_undef(rad[i]) ? 0 : rad[i]) : rad, k)];
function tgroups(g, m) = is_undef(g) ? undef : g[0] == "o" ? (m[0] == "f" ? undef : ["o", trp(g[1], m), g[2], g[3], g[4] + (m[0] == "r" ? m[1] : 0)]) : ["g", [for (v = g[1]) [for (q = v) trp(q, m)]]];
// ["g", corners] or ["o", centre, rx, ry, turn]
// rr: the radius of a round(...) round it, which is the same as corner: on a shape whose corners are sharp
function outl(n, shapes, rr) = n[0] == "i" ? (let(f = fnd(n[1], shapes)) is_undef(f) ? undef : outl(f[1], shapes, rr)) : n[0] != "c" ? undef
  : let(f = n[1], a = n[2], cr = !is_undef(rr) ? rr : nv(a, "corner", 0), K = 8)
    !is_undef(rr) && (has(a, "corner") || !isin(f, ["rect", "polygon", "ngon", "move", "turn"])) ? undef : f == "round" ? outl(pa(a, 0), shapes, a1(a)) :
    f == "rect" ? (let(w = a0(a), h = a1(a), c = nv(a, "center", [0, 0]), tu = nv(a, "turn", 0)) ["g", [for (v = vgroups([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]], cr, K)) [for (q = v) rot2(q, tu) + c]]])
    : f == "polygon" ? (let(P = a0(a)) ["g", vgroups(area2(P) < 0 ? [for (i = [len(P) - 1 : -1 : 0]) P[i]] : P, area2(P) < 0 && is_list(cr) ? [for (i = [len(P) - 1 : -1 : 0]) cr[i]] : cr, (is_list(cr) || cr > 0) ? K : 0)])
    : (f == "ngon" || f == "gear") ? ["g", vgroups(f == "gear" ? gear_pts(a) : ngon_pts(a), is_undef(rr) ? 0 : rr, is_undef(rr) ? 0 : K)] : f == "circle" ? (let(r = has(a, "r") ? nv(a, "r") : nv(a, "d") / 2) ["o", nv(a, "center", [0, 0]), r, r, 0])
    : f == "ellipse" ? ["o", nv(a, "center", [0, 0]), a0(a) / 2, a1(a) / 2, nv(a, "turn", 0)]
    : f == "move" ? tgroups(outl(pa(a, 0), shapes, rr), ["m", nv(a, "by", [0, 0])]) : f == "turn" ? tgroups(outl(pa(a, 0), shapes, rr), ["r", a1(a)])
    : f == "path" ? (let(P = path_pts(a), z = len(P) - 1, Q = norm(P[z] - P[0]) < 1e-4 ? [for (i = [0 : z - 1]) P[i]] : P) ["g", [for (q = area2(Q) < 0 ? [for (i = [len(Q) - 1 : -1 : 0]) Q[i]] : Q) [q]]]) : undef;
function flatg(g) = [for (v = g[1]) each v];
function mid2(P) = let(b = bbp(P)) (b[0] + b[1]) / 2;
function unwrap(v, i = 1, acc) = let(acc = is_undef(acc) ? [v[0]] : acc) i >= len(v) ? acc : unwrap(v, i + 1, concat(acc, [acc[i - 1] + ((v[i] - acc[i - 1] + 540) % 360 + 360) % 360 - 180]));
// the angles at which a circle meets the corners of the outline G it is lofted to
function angs(G, cx) = unwrap([for (q = flatg(G)) atan2(q[1] - cx[1], q[0] - cx[0])]);
// M: into how many pieces each side is cut, so that a circle facing a long straight side stays round
function subd(P, M) = let(n = len(P)) [for (i = [0 : n - 1]) for (j = [0 : M[i] - 1]) P[i] + (P[(i + 1) % n] - P[i]) * j / M[i]];
function rowof(o, A, M) = o[0] == "g" ? subd(flatg(o), M) : let(n = len(A)) [for (i = [0 : n - 1]) for (j = [0 : M[i] - 1]) let(b = i == n - 1 ? A[0] + 360 : A[i + 1], g = A[i] + (b - A[i]) * j / M[i] - o[4]) o[1] + rot2([o[2] * cos(g), o[3] * sin(g)], o[4])];
// Does another loft of the same kind end on this sketch? Each then runs a hair into the other, so that no sheet is left between them.
function loftof(f) = f[1] == "loft" ? pa(f[2], 0) : (f[1] == "cut" && has(f[2], "loft")) ? na(f[2], "loft") : undef;
function loftend(name, cut, i) = len([for (s = S) if (s[0] == "feat" && s[1] != name && s[2][0] == "c" && (s[2][1] == "cut") == cut) let(l = loftof(s[2])) if (!is_undef(l) && l[0] == "l" && isin(SK[i][0], [for (x = l[1]) idn(x)])) 1]) > 0;
function mkloft(name, cut, a, recs, frms) = let(ln = cut ? na(a, "loft") : pa(a, 0), ids = (!is_undef(ln) && ln[0] == "l") ? [for (x = ln[1]) x[0] == "i" ? skidx(x[1]) : undef] : [undef])
  (isin(undef, ids) || len(ids) < 2) ? fail(name, "loft needs a list of two or more sketches")
  : let(F = [for (i = ids) skframe(i, recs, frms)], O = [for (i = ids) let(o = outl(sktree(i), SK[i][2])) is_undef(o) && len(SK[i][4]) == 1 ? outl(fnd(SK[i][4][0][0], SK[i][5])[1], SK[i][5]) : o], bad = [for (i = ids) each SK[i][6]], n = len(ids))
    len(bad) > 0 ? fail(name, str("can't draw ", bad[0])) : isin(undef, F) ? fail(name, "can't find the plane of one of its sketches")
    : isin(undef, O) ? fail(name, "lofts only rect, circle, ellipse, polygon, ngon or path outlines, without holes")
    : let(gs = [for (o = O) if (o[0] == "g") o], anyo = len(gs) < n, cnt = [for (g = gs) len(flatg(g))], G = gs[0])
      (len(gs) > 0 && min(cnt) != max(cnt)) ? fail(name, "its outlines have different numbers of corners: give them the same")
      : len([for (i = [1 : n - 1]) if (F[i][3] * F[0][3] < 0.05) 1]) > 0 ? fail(name, "loft round a bend: use a sweep")
      : let(A = len(gs) == 0 ? [for (i = [0 : 95]) i * 3.75] : angs(G, mid2(flatg(G))), m = [for (i = [0 : len(A) - 1]) (anyo && len(gs) > 0) ? max(1, ceil(abs((i == len(A) - 1 ? A[0] + 360 : A[i + 1]) - A[i]) / 3.75)) : len(A) <= 40 ? 6 : 1],   // a side that twists is a curved face: several pieces
          rows = [for (i = [0 : n - 1]) [for (q = rowof(O[i], A, m)) fromsk(F[i], q)]],
          t = csum([for (i = [0 : n - 2]) norm(fromsk(F[i + 1], mid2(rowof(O[i + 1], A, m))) - fromsk(F[i], mid2(rowof(O[i], A, m))))]),
          flat = n == 2 && !anyo && len([for (j = [0 : len(rows[0]) - 1]) let(k = (j + 1) % len(rows[0]), u = rows[0][k] - rows[0][j], v = rows[1][k] - rows[1][j]) if (norm(cross(u, v)) > 1e-4 * (1 + norm(u) * norm(v))) 1]) == 0,
          per = flat ? 1 : n == 2 ? 10 : 14, X = concat([for (i = [0 : n - 2]) for (k = [0 : per - 1]) t[i] + (t[i + 1] - t[i]) * k / per], [t[n - 1]]), wb = wbasis(t), W = [for (x = X) wts(t, x, wb)],
          out = [for (w = W) [for (j = [0 : len(rows[0]) - 1]) w * [for (r = rows) r[j]]]])
        let(dz = fromsk(F[n - 1], mid2(rowof(O[n - 1], A, m))) - fromsk(F[0], mid2(rowof(O[0], A, m))), s0 = F[0][3] * dz > 0 ? 1 : -1, s1 = F[n - 1][3] * dz > 0 ? 1 : -1) [solidrec(name, cut, [skinned(concat(loftend(name, cut, ids[0]) ? [[for (q = out[0]) q - s0 * F[0][3] * 0.002]] : [], out,
          loftend(name, cut, ids[n - 1]) ? [[for (q = out[len(out) - 1]) q + s1 * F[n - 1][3] * 0.002]] : []))], [F[0][0], -s0 * F[0][3], F[n - 1][0], s1 * F[n - 1][3]]), [], []];
// ---- threads: the round face it goes on, as [a point on the axis, axis, a direction across it, radius, low end, high end, inside?]
function roundloop(P) = let(b = bbp(P), c = (b[0] + b[1]) / 2, r = norm(P[0] - c)) (len(P) >= 24 && max([for (q = P) abs(norm(q - c) - r)]) < 0.002 * r + 0.001) ? [c, r, area2(P) < 0] : undef;
function rounds(r) = r[2][0] == "c" ? [for (q = r[2][1]) [q, r[2][2] / 2, true]] : let(L = loops_of(r)) is_undef(L) ? [] : [for (P = L) let(o = roundloop(P)) if (!is_undef(o)) [o[0], o[1], r[1] == "cut" ? !o[2] : o[2]]];
function roundface(n, recs) = let(m = n[0] == "m", nm = m ? (n[1][0] == "d" ? idn(n[1][1]) : idn(n[1])) : idn(n[1]), k = is_undef(nm) ? undef : recidx(nm, recs), r = is_undef(k) ? undef : recs[k])
  (!is_undef(r) && r[1] == "rev" && m && (n[2] == "side" || n[2] == "wall")) ? (let(q = piecesk(pa(n[3], 0), r), x = r[9][0] == "x") is_undef(q) ? undef : let(i = x ? 1 : 0, j = 1 - i, h = q[0][i] - r[9][1], d = q[1] - q[0]) abs(q[1][i] - q[0][i]) > 1e-4 ? undef
      : [fromsk(r[3], x ? [0, r[9][1]] : [r[9][1], 0]), x ? r[3][1] : r[3][2], x ? r[3][2] : r[3][1], abs(h), min(q[0][j], q[1][j]), max(q[0][j], q[1][j]), (x ? -d[0] : d[1]) * h < 0])
  : (is_undef(r) || !(r[1] == "add" || r[1] == "cut") || (m && n[2] != "near") || (!m && !isside(n[2]))) ? undef
  : let(C = rounds(r), p = m ? ev(pa(n[3], 0)) : undef, q = is_list(p) ? tosk(r[3], p) : undef, D = [for (c = C) is_undef(q) ? 0 : abs(norm(q - c[0]) - c[1])], g = [for (i = [0 : 1 : len(C) - 1]) if (D[i] == min(D)) C[i]])
    (len(g) != 1) ? undef : let(ext = [for (j = [0 : 1 : len(recs) - 1]) let(s = recs[j]) if (s[1] == "add" && abs(s[3][3] * r[3][3]) > 0.999) let(w = s[3][3] * r[3][3], o = (s[3][0] - r[3][0]) * r[3][3]) each [o + w * s[4], o + w * s[5]]])
      let(c = fromsk(r[3], g[0][0]), lo = r[4] < -BIG / 2 ? min(ext) : r[4], hi = r[5] > BIG / 2 ? max(ext) : min(r[5], max(concat([r[4]], ext))),
          S = g[0][2] ? [] : [for (s = recs) if (s[1] == "add" && s[0] != r[0] && abs(s[3][3] * r[3][3]) > 0.9999) let(w = s[3][3] * r[3][3], o = (s[3][0] - r[3][0]) * r[3][3], e = [o + w * s[4], o + w * s[5]], q = tosk(s[3], c)) if (len([for (y = rounds(s)) if (!y[2] && norm(y[0] - q) < 0.005 && abs(y[1] - g[0][1]) < 0.005) 1]) > 0) [min(e), max(e)]], E2 = runon(lo, hi, S))
      [c, r[3][3], r[3][1], g[0][1], E2[0], E2[1], g[0][2]];
function runon(lo, hi, S) = let(l = min(concat([lo], [for (s = S) if (s[0] < lo && s[1] > lo - 0.005) s[0]])), h = max(concat([hi], [for (s = S) if (s[1] > hi && s[0] < hi + 0.005) s[1]]))) (l == lo && h == hi) ? [lo, hi] : runon(l, h, S);
// does something wider stand at the far end of the rod (or a floor in the hole)? The thread then starts half a pitch from it, and does not run out
function isshut(recs, c, far, up, inn) = let(y = cross(c[1], c[2]), n = len([for (g = [0 : 3]) let(q = c[0] + c[1] * (far - up * 0.05) + (cos(90 * g + 10) * c[2] + sin(90 * g + 10) * y) * c[3] * (inn ? 0.97 : 1.03)) if (len([for (r = recs) if (inrec(r, q)) 1]) > 0) 1])) n == 4;
function inrec(r, p) = r[1] == "add" ? (let(z = (p - r[3][0]) * r[3][3]) z > r[4] && z < r[5] && inloops(r, tosk(r[3], p)))
  : r[1] == "rev" ? (let(x = r[9][0] == "x", o = fromsk(r[3], x ? [0, r[9][1]] : [r[9][1], 0]), a = x ? r[3][1] : r[3][2], h = (p - o) * a, d = norm(p - o - h * a), k0 = r[3][x ? 1 : 2] * r[3][0], b = r[10])
      inloops(r, x ? [h, r[9][1] + d] : [r[9][1] + d, h]) || inloops(r, x ? [h, r[9][1] - d] : [r[9][1] - d, h])) : false;
function inloops(r, q) = let(c = r[2][0] == "sk" ? COMPS[r[2][1]] : r[2][0] == "t" ? comp(r[2][1], SK[r[2][2]][2]) : r[2][0] == "pp" ? pnode(r[2][1]) : ["u"]) c[0] == "u" ? false : memb(c, q);
function mkthread(name, a, recs) = let(c = is_undef(pa(a, 0)) ? undef : roundface(pa(a, 0), recs), p = nv(a, "pitch"), fn = na(a, "from"), ff = is_undef(fn) ? undef : facefr(fn, recs))
  !is_num(p) ? fail(name, "thread needs a pitch") : is_undef(c) ? fail(name, "can't find the round face of this thread (use name.sides on a plain rod, or name.wall on a round hole)")
  : is_undef(ff) ? fail(name, "thread needs from: a flat end of its rod or hole") : abs(ff[3] * c[1]) < 0.999 ? fail(name, "thread needs from: a flat end of its rod or hole")
  : let(inn = c[6], L = nv(a, "length"), dep = nv(a, "depth", p * (inn ? 0.5413 : 0.6134)), an = nv(a, "angle", 60), ro = nv(a, "root", p / (inn ? 8 : 6)), lh = idn(na(a, "hand")) == "left",
      top = (ff[0] - c[0]) * c[1], up = ff[3] * c[1] > 0 ? 1 : -1, far = up > 0 ? c[4] : c[5], span = abs(top - far), shut = isshut(recs, c, far, up, inn), full = !is_num(L) || (shut ? L > span - p / 2 : L + ro / 2 + dep * tan(an / 2) > span),
      z0 = (full && shut) ? far + up * p / 2 : full ? far - up * (1 + (is_undef(THREAD_TURN) ? (inn ? 0.04 : 0.1125) : THREAD_TURN)) * p : top - up * L, len = abs(top - z0) + 1.5 * p, sg = inn ? -1 : 1, e = 0.02 * c[3] + 0.05, w = ro / 2 + (dep + e) * tan(an / 2),
      V = spiral_sweep([[-sg * dep, -ro / 2], [sg * e, -w], [sg * e, w], [-sg * dep, ro / 2]], h = len, r = c[3], turns = (lh ? -1 : 1) * len / p, $fn = 96),
      z = c[1] * up, x = c[2], y = cross(z, x), o = c[0] + c[1] * (z0 + up * len / 2))
    2 * w > p + 2 * e ? fail(name, "its groove is wider than its pitch") : [[let(k = solidrec(name, true, [[[for (q = V[0]) o + x * q[0] + y * q[1] + z * q[2]], V[1]]])[0]) upd(k, 9, [[c[0] + c[1] * far, x, y, z], span + 2 * p, 4 * c[3]])], [], []];
function mkbosl(name, f, a, recs, frms) = let(fb = fbad(f, a), cut = f == "cut")
  len(fb) > 0 ? fail(name, str("can't use ", fb[0])) : f == "thread" ? mkthread(name, a, recs) : (f == "loft" || has(a, "loft")) ? mkloft(name, cut, a, recs, frms)
  : (f == "tube" || (cut && is_undef(pa(a, 0)))) ? mktube(name, cut, a, frms) : mksweep(name, cut, a, recs, frms);
// rib([p, q], on: plane, thickness:) between two flat faces at right angles: the triangle that the line and the two faces close
function mkrib(name, a, recs) = let(on = na(a, "on"), pf = is_undef(on) ? undef : planefr(on, recs), P = a0(a), w = nv(a, "thickness"),
    no = [[], [], [str(name, ": can't draw this rib (extrude a polygon instead)")]])
  (is_undef(pf) || !is_list(P) || len(P) != 2 || !is_num(w)) ? no
  : let(p = fromsk(pf, P[0]), q = fromsk(pf, P[1]),
      on1 = function(p, q) [for (r = recs) if (r[1] == "add") for (d = DIRS) let(v = far(r[10], d[1])) if (abs(d[1] * pf[3]) < 0.001 && !is_undef(v) && abs(p * d[1] - v) < 0.01 && q * d[1] > v + 0.01 && inbox(p, r[10])) d[1]],
      np = on1(p, q), nq = on1(q, p))
    (len(np) == 0 || len(nq) == 0 || abs(np[0] * nq[0]) > 0.001) ? no
    : let(c = p + nq[0] * ((q - p) * nq[0]), c2 = q + np[0] * ((p - q) * np[0]), P2 = [tosk(pf, p), tosk(pf, q), tosk(pf, c), tosk(pf, c2)], cn = P2[2] + (P2[3] - P2[2]) * 0)
      // the corner lies on both faces: from q's face at p's height, or the other way round
      let(k = tosk(pf, p + nq[0] * ((q - p) * nq[0]) ), o = u2(k - P2[0]) * 0.01 + u2(k - P2[1]) * 0.01, T0 = [P2[0] - u2(P2[1] - k) * 0.01, P2[0], P2[1], P2[1] - u2(P2[0] - k) * 0.01, k + o])
        [[rec(name, "add", ["pp", area2(T0) > 0 ? T0 : [for (i = [4 : -1 : 0]) T0[i]]], pf, -w / 2, w / 2, [], bbp(T0))], [], []];
function inbox(p, b) = len([for (j = [0 : 2]) if (!is_undef(b[0][j]) && (p[j] < b[0][j] - 0.01 || p[j] > b[1][j] + 0.01)) 1]) == 0;
// copies of features: mirror(f, across: plane), repeat(f, count:, by:) or repeat(f, at: points), spin(f, count:, about: x y or z).
// A copy is the original's records again with the frame moved, added where the copy line stands. Returns [records to add, warnings, errors]
function cnames(n) = n[0] == "i" ? [n[1]] : (n[0] == "b" && n[1] == "+") ? concat(cnames(n[2]), cnames(n[3])) : [undef];
function isrec(r, names) = len([for (nm = names) if (r[0] == nm || r[0] == str(nm, "#cb") || r[0] == str(nm, "#cs") || r[0] == str(nm, "#pt")) 1]) > 0;
function v3(p) = len(p) == 2 ? [p[0], p[1], 0] : p;
function rotv(w, ax, g) = ax == "x" ? [w[0], w[1] * cos(g) - w[2] * sin(g), w[1] * sin(g) + w[2] * cos(g)]
  : ax == "y" ? [w[0] * cos(g) + w[2] * sin(g), w[1], -w[0] * sin(g) + w[2] * cos(g)] : [w[0] * cos(g) - w[1] * sin(g), w[0] * sin(g) + w[1] * cos(g), w[2]];
function flipv(w, m) = w - 2 * (w * m) * m;
// tf: ["t", by] moved, ["r", axis, angle] turned about an axis through the origin, ["m", point, normal] mirrored
function tfr(fr, tf) = tf[0] == "t" ? [fr[0] + tf[1], fr[1], fr[2], fr[3]]
  : tf[0] == "r" ? [for (w = fr) rotv(w, tf[1], tf[2])]
  : [tf[1] + flipv(fr[0] - tf[1], tf[2]), flipv(fr[1], tf[2]), flipv(fr[2], tf[2]), flipv(fr[3], tf[2])];
function copyrec(r, name, tf) = let(fr = tfr(r[3], tf), bb0 = r[2][0] == "sk" ? skbb(r[2][1]) : r[2][0] == "pp" ? bbp(r[2][1]) : r[2][0] == "t" ? skbb(r[2][2]) : undef,
    bb = (is_undef(bb0) || r[1] == "cut" || r[1] == "keep" || r[1] == "half") ? undef : (r[1] == "rev") ? revbb(bb0, r[9][0], r[9][1]) : (r[1] == "add") ? bb0 : undef)
  [str(name, r[0][len(r[0]) - 3] == "#" ? str("#", r[0][len(r[0]) - 2], r[0][len(r[0]) - 1]) : ""), r[1], r[2], fr, r[4], r[5], r[6], r[7], r[8], r[1] == "flare" ? [r[9][0], tfr(r[9][1], tf)] : r[9], wbox(fr, r[4], r[5], bb), [for (w = r[11]) concat([tfr(w[0], tf)], [for (i = [1 : 4]) w[i]])], r[12], []];
function midplane(n, recs) = let(fa = facefr(pa(n[2], 0), recs), fb = facefr(pa(n[2], 1), recs))
  (is_undef(fa) || is_undef(fb)) ? undef : [(fa[0] + fb[0]) / 2, fb[1], fb[2], fb[3]];
// A copy has only the rounding that is copied with it (boss + soft), so undo what the other fillets did to this record. undef when a fillet
// that is copied came after one that isn't.
function unround(r, names) = let(h = r[13], k = [for (i = [0 : 1 : len(h) - 1]) if (!isin(h[i][0], names)) i])
  (is_undef(h) || len(k) == 0) ? r : len([for (i = [k[0] : len(h) - 1]) if (isin(h[i][0], names)) 1]) > 0 ? undef : let(o = h[k[0]]) [for (i = [0 : len(r) - 1]) i == 2 ? o[1] : i == 6 ? o[2] : i == 11 ? o[3] : i == 12 ? o[4] : r[i]];
function mkcopy(name, f, a, recs) =
  let(names = cnames(pa(a, 0)), src0 = [for (r = recs) if (isrec(r, names)) unround(r, names)], src = isin(undef, src0) ? [] : src0,
      bad = [for (r = src) if (!isin(r[1], ["add", "addv", "cutv", "flare", "cut", "rev", "revcut", "half"])) r[0]], fb = fbad(f, a))
  len(fb) > 0 ? [[], [], [str(name, ": can't use ", fb[0])]] :
  len(src0) > 0 && len(src) == 0 ? [[], [], [str(name, ": can't copy one of two fillets on a feature")]] :
  (len(src) == 0 || isin(undef, names)) ? [[], [], [str(name, ": can't find the feature to copy")]]
  : len(bad) > 0 ? [[], [], [str(name, ": can't copy ", bad[0])]]
  : let(q = copies(name, f, a, src, recs)) len(q[2]) > 0 ? q : let(
      // The kernel makes a copied fillet again on the solid as it is there. For one that was picked by a point that may be a longer or shorter
      // edge than on the original, so such a rounding is only copied when it went all round and the copy stands clear of everything else.
      bad = [for (i = [0 : 1 : len(q[0]) - 1]) let(c = q[0][i], r = src[i % len(src)]) len([for (h = r[13]) if (isin(h[0], names) && nearfillet(h[0])) 1]) > 0
        && (len(r[12]) > 0 || len([for (o = recs) if (rkind(o) == 1 && boxmeet(truebox(o), truebox(c))) 1]) > 0)])
    !isin(true, bad) ? q : [[for (i = [0 : len(q[0]) - 1]) bad[i] ? plaincopy(q[0][i], src[i % len(src)]) : q[0][i]], concat(q[1], [str(name, ": the rounded edge is left sharp on the copy")]), []];
function nearfillet(nm) = len([for (s = S) if (s[0] == "feat" && s[1] == nm && s[2][0] == "c" && (s[2][1] == "fillet" || s[2][1] == "chamfer") && hasnear(s[2])) 1]) > 0;
function hasnear(n) = n[0] == "c" ? len([for (x = n[2]) if ((x[0] == "k" && x[1] == "near") || hasnear(x[0] == "p" ? x[1] : x[2])) 1]) > 0 : n[0] == "b" ? hasnear(n[2]) || hasnear(n[3]) : false;
function plaincopy(c, r) = let(o = r[13][0]) [for (i = [0 : len(c) - 1]) i == 2 ? o[1] : i == 6 ? o[2] : i == 11 || i == 12 ? [] : c[i]];
function copies(name, f, a, src, recs) =
  f == "mirror" ? (let(pn = na(a, "across"), pf = is_undef(pn) ? undef : (pn[0] == "c" && pn[1] == "mid") ? midplane(pn, recs) : planefr(pn, recs))
      is_undef(pf) ? [[], [], [str(name, ": can't find the plane to mirror across")]]
      : [[for (r = src) copyrec(r, name, ["m", pf[0], pf[3]])], [], []])
  : f == "repeat" ? (let(pts = has(a, "at") ? nv(a, "at") : undef, by = nv(a, "by"), c = nv(a, "count"),
        offs = is_list(pts) ? [for (i = [1 : 1 : len(pts) - 1]) v3(pts[i]) - v3(pts[0])] : (is_list(by) && is_num(c)) ? [for (i = [1 : 1 : c - 1]) i * v3(by)] : undef)
      (is_undef(offs) || len([for (o = offs) if (!is_num(o[0] + o[1] + o[2])) 1]) > 0) ? [[], [], [str(name, ": repeat needs count and by, or a list of points")]]
      : [[for (o = offs) for (r = src) copyrec(r, name, ["t", o])], [], []])
  : (let(c = nv(a, "count"), ax = idn(na(a, "about")), st = nv(a, "step", is_num(c) ? 360 / c : undef))
      (!is_num(c) || !is_num(st) || !isin(ax, ["x", "y", "z"])) ? [[], [], [str(name, ": spin needs count and about: x, y or z")]]
      : [[for (i = [1 : 1 : c - 1]) for (r = src) copyrec(r, name, ["r", ax, i * st])], [], []]);
// Rounded and beveled edges change the records made so far. What can't be drawn is left sharp, always with a note that says so.
function isflat(f) = !is_undef(fnd(f, DIRS)) || isin(f, ["end", "start", "floor"]);
function isside(f) = isin(f, ["sides", "side", "wall", "walls"]);
function sameaxis(fa, fb) = abs(fa[3] * fb[3]) > 0.9999;
EFLAGS = ["vertical", "horizontal", "straight", "circular", "convex", "concave"];
// what an edges() argument names: [feature, face word or "" for all of it, the tree] with undef for a feature that can't be followed
function erefs(n, recs) = let(t = n[0]) t == "b" ? concat(erefs(n[2], recs), erefs(n[3], recs))
  : t == "i" ? (isin(n[1], EFLAGS) && is_undef(recidx(n[1], recs)) ? [] : [[n[1], "", n]])
  : (t == "m" && n[2] == "side" && n[1][0] == "i" && rimpiece(pa(n[3], 0), n[1][1], recs)) ? [[n[1][1], "sides", n]]
  : t == "d" ? [[idn(n[1]), n[2], n]] : (t == "m" && (n[2] == "side" || n[2] == "wall" || n[2] == "near")) ? [[n[1][0] == "d" ? idn(n[1][1]) : idn(n[1]), "piece", n]] : [[undef, "", n]];
// block.side(outline.rim) or block.side(outline): every side that shape made, when it is the only one in the sketch
function rimpiece(t, nm, recs) = let(i = recidx(nm, recs), r = is_undef(i) ? undef : recs[i]) !is_undef(r) && r[2][0] == "sk" && len(SK[r[2][1]][4]) == 1
  && ((t[0] == "d" && t[2] == "rim") || (t[0] == "i" && (t[1] == "rim" || !is_undef(fnd(t[1], SK[r[2][1]][4])))));
function esum(e) = (e[0] == "b" && e[1] == "+") ? concat(esum(e[2]), esum(e[3])) : [e];
function mkedge(name, kind, a, recs) = let(what = kind == 1 ? "rounded edge" : "beveled edge", size = a1(a), extra = [for (x = a) if (x[0] == "k" && x[1] != "run_on") x[1]],
    sharp = function(why) [recs, [str(name, ": ", what, " left sharp (", why, ")")]])
  len(extra) > 0 ? sharp(str(extra[0], ": is not read here")) : is_list(size) ? sharp("two sizes on one edge") : !is_num(size) ? sharp("its size can't be worked out") : size <= 0 ? [recs, []]
  : let(q = edgeall(name, kind, size, what, esum(pa(a, 0)), recs, []), over = len([for (i = [len(recs) : 1 : len(q[0]) - 1]) if (q[0][i][1] == "flare" && q[0][i][9][2] == "over") 1]) > 0)
    [[for (i = [0 : 1 : len(q[0]) - 1]) let(r = q[0][i], o = recs[i]) (i < len(recs) && r[0] == o[0] && (r[2] != o[2] || r[6] != o[6] || r[11] != o[11] || r[12] != o[12])) ? upd(r, 13, concat(r[13], [[name, o[2], o[6], o[11], o[12]]])) : r], over ? concat(q[1], [str(name, ": its foot stops where it reaches an edge that is already rounded")]) : meetsround(recs, q[0]) ?
      concat(q[1], [str(name, ": it meets an edge that an earlier step rounded. 3D Builds runs on along that edge, here it stops there. ", kind == 1 ? "Put both edges in one fillet" : "Put the chamfer before the fillet")]) : q[1]];
// An edge that meets one which is round already has no corner there: it turns smoothly into the end of that round, and the kernel goes on down
// along it. That isn't drawn. A bevel leaves a corner, and edges of one fillet meet in a corner too.
// the rounded edges of a record as [from, to] in space. kinds: 1 round, 2 bevel
function softsegs(r, kinds) = !(r[1] == "add" || r[1] == "cut") ? [] : let(E = [for (m = r[6]) if (isin(m[2], kinds)) m], L = len(E) == 0 ? undef : r[2][0] == "c" ? [for (c = r[2][1]) circ_pts(c, r[2][2] / 2)] : loops_of(r))
  concat(is_undef(L) ? [] : [for (m = E) let(S = [for (e = r[12]) if (abs(e[2] - m[0]) < 0.01) e]) for (P = L) for (i = [0 : len(P) - 1]) let(a = P[i], b = P[(i + 1) % len(P)], n = norm(b - a)) if (n > 1e-4)
      let(d = (b - a) / n, C = [for (e = S) if (segdist((e[0] + e[1]) / 2, a, b) < 0.01 || segdist((a + b) / 2, e[0], e[1]) < 0.01) [(e[0] - a) * d, (e[1] - a) * d]], T = qs([for (t = concat([0, n], [for (c = C) each c])) if (t >= 0 && t <= n) t]))
      for (k = [0 : 1 : len(T) - 2]) if (T[k + 1] - T[k] > 0.01 && len([for (c = C) let(t = (T[k] + T[k + 1]) / 2) if (t > c[0] && t < c[1]) 1]) == 0) [fromsk(r[3], a + d * T[k], m[0]), fromsk(r[3], a + d * T[k + 1], m[0])]],
    [for (w = r[11]) if (isin(w[1], kinds)) [w[0][0] + w[0][3] * w[3], w[0][0] + w[0][3] * w[4]]]);
function segbox(e) = [[for (j = [0 : 2]) min(e[0][j], e[1][j])], [for (j = [0 : 2]) max(e[0][j], e[1][j])]];
function segsbox(E) = [[for (j = [0 : 2]) min([for (e = E) min(e[0][j], e[1][j])])], [for (j = [0 : 2]) max([for (e = E) max(e[0][j], e[1][j])])]];
// do two lines in space touch, at an angle?
function segscross(e, f) = let(u = e[1] - e[0], v = f[1] - f[0], w = e[0] - f[0], n = cross(u, v), q = n * n) sqrt(q) < SHARP * norm(u) * norm(v) ? false
  : let(s = max(0, min(1, cross(v, w) * n / q)), t = max(0, min(1, cross(u, w) * n / q))) norm(w + u * s - v * t) < 0.015;
// (only a record that comes near one that changed can matter, and most don't)
function meetsround(was, now) = let(near = [for (i = [0 : 1 : len(was) - 1]) let(a = was[i], b = now[i]) if (a[6] != b[6] || a[11] != b[11] || a[12] != b[12]) truebox(b)],
    O = [for (r = was) if (len(r[6]) + len(r[11]) > 0) let(tb = truebox(r)) if (len([for (b = near) if (boxmeet(tb, b, 0.1)) 1]) > 0) each softsegs(r, [1])]) len(O) == 0 ? false
  : let(ob = segsbox(O), N = [for (i = [0 : 1 : len(was) - 1]) let(a = was[i], b = now[i]) if (a[6] != b[6] || a[11] != b[11] || a[12] != b[12]) let(A = softsegs(a, [1, 2]))
        for (e = softsegs(b, [1, 2])) if (boxmeet(segbox(e), ob, 0.02)) let(c = (e[0] + e[1]) / 2) if (len([for (o = A) if (norm(cross(u3(o[1] - o[0]), c - o[0])) < 0.01 && (c - o[0]) * (c - o[1]) < 0) 1]) == 0) e])
  len(N) == 0 ? false : let(nb = segsbox(N), P = [for (o = O) if (boxmeet(segbox(o), nb, 0.02)) o]) len([for (e = N) let(k = segbox(e)) for (o = P) if (boxmeet(segbox(o), k, 0.02) && segscross(e, o)) 1]) > 0;
// Straight edges picked with near: a point. The kernel rounds only the stretch that the point lies on, so the new wedges end where it does.
function trimto(p, recs, was) = let(M0 = [for (i = [0 : 1 : len(recs) - 1]) let(r = recs[i], n = i < len(was) ? len(was[i][11]) : 0) if (is_list(r[11]) && len(r[11]) > n) [i, n]])
  len(M0) == 0 ? recs : let(w = recs[M0[0][0]][11][M0[0][1]], o = w[0][0], ax = w[0][3], cutter = recs[M0[0][0]][1] == "cut",
    along = function(v) [let(a = (v[0][0] - o) * ax + v[3] * (v[0][3] * ax)) a, let(b = (v[0][0] - o) * ax + v[4] * (v[0][3] * ax)) b],
    Z = [for (m = M0) for (i = [m[1] : len(recs[m[0]][11]) - 1]) each along(recs[m[0]][11][i])], A = o + ax * min(Z), B = o + ax * max(Z),
    same = len([for (m = M0) for (i = [m[1] : len(recs[m[0]][11]) - 1]) let(v = recs[m[0]][11][i], d = v[0][0] - o) if (norm(d - ax * (d * ax)) > 0.01 || abs(v[0][3] * ax) < 0.9999) 1]) == 0,
    M = same ? reaching(was, [[for (j = [0 : 2]) min(A[j], B[j]) - 1], [for (j = [0 : 2]) max(A[j], B[j]) + 1]]) : undef)
  is_undef(M) ? recs : let(W = pieces(M, A, B, w[0][1], w[0][2], cutter), N = stretches([for (x = W) [x[2], false]]), at = (p - A) * ax / norm(B - A),
    h = [for (i = [0 : 1 : len(W) - 1]) if (N[i] > 0 && at > W[i][0] - 1e-4 && at < W[i][1] + 1e-4) N[i]])
  len(h) == 0 ? "there is no edge at that point any more" : max(N) < 2 ? recs : let(I = [for (i = [0 : len(W) - 1]) if (N[i] == h[0]) i], w0 = I[0], w1 = I[len(I) - 1], L = norm(B - A), z0 = min(Z),
    lo = h[0] == 1 ? -1e9 : z0 + L * (W[w0 - 1][0] + W[w0 - 1][1]) / 2, hi = h[0] == max(N) ? 1e9 : z0 + L * (W[w1 + 1][0] + W[w1 + 1][1]) / 2)
  [for (i = [0 : len(recs) - 1]) let(m = [for (q = M0) if (q[0] == i) q[1]]) len(m) == 0 ? recs[i] : upd(recs[i], 11, [for (j = [0 : len(recs[i][11]) - 1]) let(v = recs[i][11][j]) if (j < m[0]) v
      else let(k = v[0][3] * ax, c = (v[0][0] - o) * ax, a = k > 0 ? max(v[3], lo - c) : max(v[3], c - hi), b = k > 0 ? min(v[4], hi - c) : min(v[4], c - lo)) if (b > a) [v[0], v[1], v[2], a, b]])];
function edgeall(name, kind, size, what, es, recs, notes, i = 0, recs0, picks) = i >= len(es) ? [recs, notes]
  : let(b = is_undef(recs0) ? recs : recs0, pk = !is_undef(picks) ? picks : [for (e = es) if (e[0] == "c" && e[1] == "edges" && len([for (x = e[2]) if (x[0] == "p" && len(erefs(x[1], recs)) > 0) 1]) == 0) let(q = nv(e[2], "near")) if (is_list(q) && len(q) == 3) q],
      r0 = edge1(name, kind, size, es[i], recs, pk, b), pt = es[i][0] == "c" ? nv(es[i][2], "near") : undef, r = (is_list(r0) && is_list(pt) && len(pt) == 3) ? trimto(pt, r0, recs) : r0) edgeall(name, kind, size, what, es, is_list(r) ? r : recs, is_list(r) ? notes : concat(notes, [str(name, ": ", what, " left sharp (", r, ")")]), i + 1, b, pk);
// one edges(...): the new records, or words for why not
function edge1(name, kind, s, e, recs, picks, recs0) =
  (e[0] != "c" || e[1] != "edges") ? "not an edges(...)"
  : let(ea = [for (x = e[2]) if (x[0] == "p") x[1]], near = nv(e[2], "near"), args = [for (x = ea) if (len(erefs(x, recs)) > 0 || x[0] != "i") erefs(x, recs)],
      flags = [for (x = ea) for (q = ids(x)) if (isin(q, EFLAGS) && is_undef(recidx(q, recs))) q], lost = [for (g = args) for (r = g) if (is_undef(r[0]) || is_undef(recidx(r[0], recs))) r],
      flat0 = [for (g = args) len([for (r = g) if (!isflat(r[1])) 1]) == 0], whole0 = [for (g = args) len([for (r = g) if (!isside(r[1]) && r[1] != "") 1]) == 0],
      sw = len(args) == 2 && whole0[0] && flat0[1], A = sw ? args[1] : args[0], B = sw ? args[0] : args[1])
    len([for (g = args) for (r = g) for (q = recs) if (q[0] == r[0] && len([for (m = q[6]) if (m[2] == 3) 1]) > 0) 1]) > 0 ? "beside a drafted side"
    : len(args) == 0 ? (is_list(near) && len(near) == 3 ? nearedge(name, kind, s, near, flags, recs, picks, recs0) : "an edge picked only by near: a point")
    : len(lost) > 0 ? (is_undef(lost[0][0]) ? "a name in its edges can't be followed" : str("no feature called ", lost[0][0]))
    : (isin("vertical", flags) && !is_undef(near) == false && len(args) == 1 && len(flags) == 1) ? edgevert(kind, s, A, recs)
    : (len([for (f = flags) if (f != "convex" && f != "concave") 1]) > 0) ? str("edges picked by ", flags[0])
    : len(args) > 2 ? "more than two sets of faces"
    : (len(args) == 1 && whole0[0]) ? (len(flags) == 1 && flags[0] == "concave" && len(A) == 1 && is_undef(near) ? fillall(name, kind, s, recidx(A[0][0], recs), recs) : "all edges of a feature at once")
    : let(FA = [for (r = A) facefr(r[2], recs)])
      isin(undef, FA) ? (len([for (r = A) if (!isflat(r[1])) 1]) > 0 ? "neither side of that edge is a flat end of an extrude" : "can't find that flat face")
      : (len([for (r = A) if (!isflat(r[1])) 1]) > 0 || (!is_undef(B) && len([for (r = B) if (!isside(r[1]) && r[1] != "") 1]) > 0) || !is_undef(near)) ?
        (is_undef(B) ? (is_undef(near) ? edgerim(name, kind, s, A, FA, undef, flags, recs) : "near: needs both faces of the edge, one of them flat") : edgepairs(name, kind, s, A, FA, B, near, flags, recs))
      : edgerim(name, kind, s, A, FA, B, flags, recs);
// every inside corner of one extrude that nothing else touches
function fillall(name, kind, s, k, recs) = let(r = recs[k], L = r[1] == "add" ? loops_of(r) : undef)
  (is_undef(L) || len([for (j = [0 : len(recs) - 1]) if (j != k && (rkind(recs[j]) != 1 || is_undef(recs[j][10]) || boxmeet(recs[j][10], r[10]))) 1]) > 0) ? "inside edges next to other features"
  : let(I = [for (P = L) let(n = len(P), V = corners(P)) for (i = [0 : n - 1]) if (V[i][2] && V[i][0] < 0) [P[(i + n - 1) % n], P[i], P[(i + 1) % n]]]) len(I) == 0 ? "no inside edges found" : fillstep(name, kind, s, r, I, recs);
function fillstep(name, kind, s, r, I, recs, i = 0) = i >= len(I) ? recs : let(q = fillcorner(name, kind, s, r, I[i], recs)) is_string(q) ? q : fillstep(name, kind, s, r, I, q, i + 1);
function cornerof(r, q) = [for (P = loops_of(r)) let(n = len(P)) for (i = [0 : n - 1]) if (norm(P[i] - q) < 0.01) [P[(i + n - 1) % n], P[i], P[(i + 1) % n]]][0];
function isinside(r, q) = let(C = cornerof(r, q)) !is_undef(C) && cross(C[1] - C[0], C[2] - C[1]) < 0;
// an inside corner along one extrude: fill it. C: the outline's point before, at and after the corner
function fillcorner(name, kind, s, r, C, recs) = let(th = corner_th(C[1], C[0], C[2]), d = kind == 1 ? s / tan(th) : s, A = corner_pts(C[1], C[0], C[2], d), k = len(A) - 1, in = u2(u2(C[0] - C[1]) + u2(C[2] - C[1])), P = kind == 1 ? A : [A[0], A[k]],
    m = [for (z = concat([0.02, 0.98], let(k = min(60, max(3, ceil((r[5] - r[4]) / 2)))) [for (i = [0 : k - 1]) (i + 0.5) / k])) for (f = [0.1, 0.9]) fromsk(r[3], C[1] + in * f * norm(P[floor(len(P) / 2)] - C[1]), r[4] + z * (r[5] - r[4]))])
  (th < 5 || th > 85) ? "where two sides nearly run on" : (d > norm(C[0] - C[1]) || d > norm(C[2] - C[1])) ? "it is larger than the side beside it"
  : (len(r[6]) > 0 || len(r[11]) > 0) ? "beside an end that is already rounded"
  : len([for (q = recs) if (q[0] != r[0]) for (p = m) if (q[1] == "add" ? inrec(q, p) : q[1] == "cut" ? incut(q, p) : rkind(q) != 1) 1]) > 0 ? "another feature shares that corner"
  : concat(recs, [rec(name, "add", ["pp", concat([C[1] - in * 0.01, P[0] + (C[1] - in * 0.01 - C[1])], P, [P[len(P) - 1] - in * 0.01])], r[3], r[4], r[5], [], bbp(P))]);
function incut(r, p) = let(z = (p - r[3][0]) * r[3][3]) z > r[4] && z < r[5] && (r[2][0] == "c" ? len([for (c = r[2][1]) if (norm(tosk(r[3], p) - c) < r[2][2] / 2) 1]) > 0 : r[2][0] != "sk" || inloops(r, tosk(r[3], p)));
// one edge picked only by a point on it: an upright corner of one extrude, or a straight edge of one of its ends. Anything less plain is left sharp
function nearplain(name, kind, s, p, flags, recs) = let(no = "an edge picked only by near: a point",
    H = [for (r = recs) if (r[1] == "add" || r[1] == "cut") let(z = (p - r[3][0]) * r[3][3], q = tosk(r[3], p)) if (z > r[4] - 0.01 && z < r[5] + 0.01) let(L = loops_of(r), d = is_undef(L) ? [0] : [for (P = L) for (i = [0 : len(P) - 1]) segdist(q, P[i], P[(i + 1) % len(P)])]) if (min(d) < 0.01) [r, z, q, L]])
  (len(H) != 1 || H[0][0][1] != "add" || is_undef(H[0][3])) ? no
  : let(r = H[0][0], z = H[0][1], q = H[0][2], c = [for (P = H[0][3]) let(n = len(P)) for (i = [0 : n - 1]) if (norm(P[i] - q) < 0.01) [P[(i + n - 1) % n], P[i], P[(i + 1) % n]]], ends = abs(z - r[4]) < 0.01 ? -1 : abs(z - r[5]) < 0.01 ? 1 : 0)
    (len(c) == 1 && ends == 0 && cross(c[0][1] - c[0][0], c[0][2] - c[0][1]) < 0) ? fillcorner(name, kind, s, r, c[0], recs)
    : (len(c) == 1 && ends == 0) ? (let(f = segface(r, c[0][0], c[0][1]), g = segface(r, c[0][1], c[0][2])) pair1(name, kind, s, r[0], dirframe(f[2], f[1]), r[0], dirframe(g[2], g[1]), undef, flags, recs))
    : (len(c) == 0 && ends != 0) ? pair1(name, kind, s, r[0], ends > 0 ? dirframe(r[3][3], r[3][0] + r[3][3] * r[5]) : dirframe(-r[3][3], r[3][0] + r[3][3] * r[4]), r[0], 0, p, flags, recs) : no;
// Is the edge at p already rounded? Then the kernel, which works on the solid as it is, takes some other edge that is near.
function softat(recs, p) = len([for (r = recs) if ((r[1] == "add" || r[1] == "cut") && (len(r[6]) > 0 || len(r[11]) > 0)) let(z = (p - r[3][0]) * r[3][3], q = tosk(r[3], p))
  if (len([for (m = r[6]) if (m[2] < 3 && abs(m[0] - z) < 0.01 && len([for (e = r[12]) if (abs(e[2] - z) < 0.01 && segdist(q, e[0], e[1]) < 0.01) 1]) == 0) let(L = r[2][0] == "c" ? [for (c = r[2][1]) circ_pts(c, r[2][2] / 2)] : loops_of(r)) if (is_undef(L) || len(onloop(L, q)) > 0) 1]) > 0
    || len([for (w = r[11]) let(d = p - w[0][0], t = d * w[0][3]) if (norm(d - t * w[0][3]) < 0.01 && t > w[3] && t < w[4]) 1]) > 0) 1]) > 0;
function nearedge(name, kind, s, p, flags, recs, picks, recs0) = softat(recs0, p) ? "the edge at that point is already rounded" : let(q = nearplain(name, kind, s, p, flags, recs)) !is_string(q) ? q
  : let(a = nearchain(name, kind, s, p, flags, recs, picks, recs0)) !is_undef(a) ? a : let(b = nearcross(name, kind, s, p, recs, recs0)) !is_undef(b) ? b : q;
// To round an edge picked by a point, first find where that edge is really there: it stops where a cut crosses it or another solid covers it,
// and the kernel stops with it. These work on the records as they were before this fillet.
// a record as polygons [points or circle, box], or undef for one that can't be tested by a point
function shapeof(r) = r[1] == "rev" ? [undef, [], []] : (r[1] != "add" && r[1] != "cut") ? undef : let(t = r[2][0], c = t == "sk" ? COMPS[r[2][1]] : t == "t" ? comp(r[2][1], SK[r[2][2]][2]) : t == "pp" ? pnode(r[2][1]) : ["u"])
  t == "c" ? [undef, [for (q = r[2][1]) [q - [1, 1] * r[2][2] / 2, q + [1, 1] * r[2][2] / 2]], []] : c[0] == "u" ? undef : let(Q = polys(c)) [c, [for (P = Q) bbp(P)], Q];
function within(m, x) = m[0][1] == "rev" ? inrec(m[0], x) : let(r = m[0], z = (x - r[3][0]) * r[3][3]) z > r[4] && z < r[5]
  && (is_undef(m[1][0]) ? (let(q = tosk(r[3], x)) len([for (c = r[2][1]) if (norm(q - c) < r[2][2] / 2) 1]) > 0) : memb(m[1][0], tosk(r[3], x)));
// the records that reach a box, each with its shape, or undef when one of them can't be tested
function reaching(recs, box) = let(M = [for (i = [0 : 1 : len(recs) - 1]) let(b = truebox(recs[i])) if (is_undef(b) || boxmeet(b, box)) [recs[i], shapeof(recs[i]), i]])
  (len([for (m = M) if (is_undef(m[1])) 1]) > 0 || len([for (m = M) each m[1][1]]) > 200) ? undef : M;
// own: a record whose own outline is being followed, so it needs no test: [its index, is x in it]
function lasthit(M, x, own) = let(H = [for (m = M) if (!is_undef(own) && m[2] == own[0] ? own[1] : within(m, x)) m[0]]) len(H) == 0 ? undef : H[len(H) - 1];
function solidat(M, x, own) = let(h = lasthit(M, x, own)) !is_undef(h) && h[1] != "cut";
NIP = 0.05;
// is there an edge at x between a face that looks along n1 and one that looks along n2?
function edgeat(M, x, n1, n2, own) = let(a = NIP * n1, b = NIP * n2, o = function(side) is_undef(own) ? undef : [own[0], own[1] == side])
  solidat(M, x - a - b, o(0)) && !solidat(M, x - a + b, o(1)) && !solidat(M, x + a - b, o(2));
// the same for an inside edge, along the floor of a pocket: n1 and n2 look out of the cutter
function edgein(M, x, n1, n2) = let(a = NIP * n1, b = NIP * n2) !solidat(M, x - a - b) && solidat(M, x - a + b) && solidat(M, x + a - b);
// the line from a to b in pieces [from, to, is the edge there], as parts of its length. It is tried on both sides of every place where the
// box of a shape begins or ends, so a narrow slot isn't missed, and at least every 2 mm.
function pieces(M, a, b, n1, n2, inner = false, own) = let(d = b - a, L = norm(d), k = ceil(L / 2),
    T = concat([0, 1], [for (i = [1 : 1 : k - 1]) i / k], [for (m = M) if (is_undef(own) || m[2] != own[0]) let(f = m[0][3], u = [d * f[1], d * f[2], d * f[3]], o = [(a - f[0]) * f[1], (a - f[0]) * f[2], (a - f[0]) * f[3]])
      each concat([for (z = [m[0][4], m[0][5]]) if (abs(u[2]) > 1e-6 * L) (z - o[2]) / u[2]], [for (q = m[1][1]) for (e = q) for (j = [0, 1]) if (abs(u[j]) > 1e-6 * L) (e[j] - o[j]) / u[j]])]),
    V = spaced(qs([for (t = T) if (t >= 0 && t <= 1) t]), min(0.01, L / 2) / L))
  [for (i = [0 : 1 : len(V) - 2]) [V[i], V[i + 1], let(x = a + d * (V[i] + V[i + 1]) / 2) inner ? edgein(M, x, n1, n2) : edgeat(M, x, n1, n2, own)]];
// without the numbers that are closer than d to the one before, but always with the last one
function spaced(V, d, i = 1, acc = undef) = let(A = is_undef(acc) ? [V[0]] : acc, n = len(A)) i >= len(V) ? A
  : V[i] - A[n - 1] > d ? spaced(V, d, i + 1, concat(A, [V[i]])) : i == len(V) - 1 && n > 1 ? concat([for (j = [0 : 1 : n - 2]) A[j]], [V[i]]) : spaced(V, d, i + 1, A);
// one number for each stretch of edge without a break, 0 where there is none. G: [is it there, does it start at a sharp corner]
function stretches(G, i = 0, k = 0, acc = []) = i >= len(G) ? acc : let(new = G[i][0] && (i == 0 || !G[i - 1][0] || G[i][1]), n = new ? k + 1 : k) stretches(G, i + 1, n, concat(acc, [G[i][0] ? n : 0]));
// the records in M with an outline in that plane that runs smoothly on from this one: the kernel goes on along it
function runson(M, k, L, x) = [for (m = M) let(o = m[0], z = (x[1] - o[3][0]) * o[3][3]) if (m[2] != k && o[1] != "rev" && sameaxis(o[3], x[0]) && (o[1] == "add" ? min(abs(z - o[4]), abs(z - o[5])) < 0.01 : z > o[4] - 0.01 && z < o[5] + 0.01))
  if (len([for (Q = is_undef(m[1][0]) ? [for (c = o[2][1]) circ_pts(c, o[2][2] / 2)] : m[1][2]) let(W = [for (q = Q) tosk(x[0], fromsk(o[3], q))]) for (j = [0 : len(W) - 1]) let(c = W[j], d = W[(j + 1) % len(W)]) if (norm(d - c) > 1e-4)
      for (P = L) for (i = [0 : len(P) - 1]) let(a = P[i], b = P[(i + 1) % len(P)]) if (abs(cross(u2(b - a), u2(d - c))) < SHARP && min(segdist(a, c, d), segdist(b, c, d), segdist(c, a, b), segdist(d, a, b)) < 0.02) 1]) > 0) m[2]];
function onloop(L, q) = [for (P = L) for (i = [0 : len(P) - 1]) if (segdist(q, P[i], P[(i + 1) % len(P)]) < 0.01) [P, i]];
// A point on the outline of a flat end. The kernel rounds on along every edge that runs smoothly from that one, also where the outline
// runs on into that of another extrude or cut. Here the whole rim of each of them is rounded, and the stretches of it that weren't reached
// from any of this fillet's points are then put back sharp.
// One loop of an outline as pieces of edge: [is it there, from, to, way out of its side, number of its stretch or 0, piece before, piece after,
// does it start at a sharp corner, that corner (index), end corner, the loop]. at, id: how many pieces and stretches came before
function rimloop(M, r, P, z, n1, at, id, k) = let(n = len(P), V = corners(P), S0 = [for (i = [0 : n - 1]) if (V[i][2]) i], i0 = len(S0) > 0 ? S0[0] : 0,
    G = [for (j = [0 : n - 1]) let(i = (i0 + j) % n, f = segface(r, P[i], P[(i + 1) % n]), A = fromsk(r[3], P[i], z), B = fromsk(r[3], P[(i + 1) % n], z), W = pieces(M, A, B, n1, f[2], false, [k, r[1] == "add" ? 0 : 1]))
      for (w = [0 : 1 : len(W) - 1]) [W[w][2], A + (B - A) * W[w][0], A + (B - A) * W[w][1], f[2], w == 0 && V[i][2], w == 0 ? i : -1, w == len(W) - 1 ? (i + 1) % n : -1]],
    m = len(G), N0 = stretches([for (g = G) [g[0], g[4]]]), top = max(N0), N = (len(S0) == 0 && min(N0) == 0 && N0[0] > 0 && N0[m - 1] > 0) ? [for (x = N0) x == top ? N0[0] : x] : N0)
  [for (g = [0 : m - 1]) [G[g][0], G[g][1], G[g][2], G[g][3], N[g] > 0 ? N[g] + id : 0, at + (g + m - 1) % m, at + (g + 1) % m, G[g][4], G[g][5], G[g][6], P]];
function rimloops(M, r, L, z, n1, id, k, i = 0, acc = []) = i >= len(L) ? acc : let(g = rimloop(M, r, L[i], z, n1, len(acc), id, k)) rimloops(M, r, L, z, n1, max(concat([id], [for (x = g) x[4]])), k, i + 1, concat(acc, g));
// the rims of several records: [record, its index, height on its axis, way, pieces]
function rimset(M, recs0, K, p, n1, i = 0, id = 0, acc = []) = i >= len(K) ? acc : let(r = recs0[K[i]], z = (p - r[3][0]) * r[3][3], g = rimloops(M, r, loops_of(r), z, n1, id, K[i]))
  rimset(M, recs0, K, p, n1, i + 1, max(concat([id], [for (x = g) x[4]])), concat(acc, [[r, K[i], z, r[3][3] * n1 > 0 ? 1 : -1, g]]));
// the stretches reached from those in S: another outline's stretch starts or ends on one of them, and runs the same way
function reached(Z, S, t = 0) = t > 8 ? S : let(on = [for (a = Z) for (g = a[4]) if (g[4] > 0 && isin(g[4], S)) g],
    more = [for (b = Z) for (g = b[4]) if (g[4] > 0 && !isin(g[4], S)) if (len([for (h = on) if (cross3(u3(g[2] - g[1]), u3(h[2] - h[1])) < SHARP && (g[2] - g[1]) * (h[2] - h[1]) > 0
      && min(segdist(g[1], h[1], h[2]), segdist(g[2], h[1], h[2]), segdist(h[1], g[1], g[2]), segdist(h[2], g[1], g[2])) < 0.02) 1]) > 0) g[4]])
  len(more) == 0 ? S : reached(Z, concat(S, more), t + 1);
function cross3(a, b) = norm(cross(a, b));
function nearchain(name, kind, s, p, flags, recs, picks, recs0) = let(
    onit = function(r) let(L = loops_of(r)) !is_undef(L) && len(onloop(L, tosk(r[3], p))) > 0,
    plain = function(r) (r[1] == "add" || r[1] == "cut") && isin(r[2][0], ["sk", "t", "pp", "c"]),
    // the flat face it is on: an end of an extrude, looking along n1
    H = [for (k = [0 : 1 : len(recs0) - 1]) let(r = recs0[k]) if (r[1] == "add" && plain(r)) let(z = (p - r[3][0]) * r[3][3]) for (e = [[r[4], -1], [r[5], 1]]) if (abs(z - e[0]) < 0.01) let(on = onit(r)) if (on || inloops(r, tosk(r[3], p))) [k, r[3][3] * e[1], on]],
    n1 = len(H) == 0 ? undef : H[0][1])
  (is_undef(n1) || len([for (h = H) if (h[1] * n1 < 0.9999) 1]) > 0) ? undef
  : let(C = [for (k = [0 : 1 : len(recs0) - 1]) let(r = recs0[k]) if (r[1] == "cut" && plain(r) && abs(r[3][3] * n1) > 0.9999) let(z = (p - r[3][0]) * r[3][3]) if (z > r[4] - 0.01 && z < r[5] + 0.01) if (onit(r)) k],
        add = len(C) == 0, K0 = add ? [for (h = H) if (h[2]) h[0]] : C)
  (len(K0) == 0 || (add && isin("concave", flags)) || (!add && isin("concave", flags) && !isin("convex", flags))) ? undef
  : let(k = K0[0], r = recs0[k], z = (p - r[3][0]) * r[3][3], way = r[3][3] * n1 > 0 ? 1 : -1, now = recs[recidx(r[0], recs)])
  let(L = loops_of(r), M1 = reaching(recs0, wbox(r[3], z - 1, z + 1, bbp([for (P = L) each P]))))
  isin([z, way, kind, s], now[6]) && !isin([z, way, kind, s], r[6]) ? (   // an earlier point of this fillet did it, if there is an edge here
    (!is_undef(M1) && len([for (o = onloop(L, tosk(r[3], p))) let(P = o[0], i = o[1], A = fromsk(r[3], P[i], z), B = fromsk(r[3], P[(i + 1) % len(P)], z), t = (p - A) * (B - A) / ((B - A) * (B - A)))
      for (w = pieces(M1, A, B, n1, segface(r, P[i], P[(i + 1) % len(P)])[2], false, [k, add ? 0 : 1])) if (w[2] && t > w[0] - 1e-4 && t < w[1] + 1e-4) 1]) > 0) ? recs : undef)
  : let(far1 = is_undef(M1) ? [] : runson(M1, k, L, [r[3], p]),
        // every extrude (or cut) with a face in that plane, when the outline runs on into another one
        K = len(far1) == 0 && len(K0) == 1 ? K0 : concat([k], [for (j = [0 : 1 : len(recs0) - 1]) let(o = recs0[j], y = (p - o[3][0]) * o[3][3]) if (j != k && o[1] == r[1] && plain(o) && abs(o[3][3] * n1) > 0.9999)
          if (add ? abs(y - (o[3][3] * n1 > 0 ? o[5] : o[4])) < 0.01 : (y > o[4] - 0.01 && y < o[5] + 0.01)) j]))
  (is_undef(M1) || len(K) > 8 || len([for (j = concat(far1, K0)) if (!isin(j, K)) 1]) > 0 || len([for (j = K) if (is_undef(loops_of(recs0[j]))) 1]) > 0) ? undef
  : let(M = len(K) == 1 ? M1 : let(B = [for (j = K) let(o = recs0[j], y = (p - o[3][0]) * o[3][3]) wbox(o[3], y - 1, y + 1, bbp([for (P = loops_of(o)) each P]))]) reaching(recs0, [[for (c = [0 : 2]) min([for (b = B) b[0][c]])], [for (c = [0 : 2]) max([for (b = B) b[1][c]])]]))
  is_undef(M) ? undef
  : let(Z = rimset(M, recs0, K, p, n1), hit0 = [for (a = Z) for (g = a[4]) if (g[4] > 0 && len([for (q = picks) if (segdist(q, g[1], g[2]) < 0.01) 1]) > 0) g[4]], hit = len(Z) == 1 ? hit0 : reached(Z, hit0),
        there = len([for (a = Z) for (g = a[4]) if (g[4] > 0 && segdist(p, g[1], g[2]) < 0.01) 1]) > 0,
        T = [for (a = Z) if (len([for (g = a[4]) if (isin(g[4], hit)) 1]) > 0) a],
        // an outline of something else that runs on from one of these
        stray = len(K) == 1 ? [] : [for (a = T) for (j = runson(M, a[1], loops_of(a[0]), [a[0][3], p])) if (!isin(j, K)) j],
        // material at a rounded edge that is in another extrude as well, which isn't rounded there. Two that are both rounded share one
        // outline: see buried
        more = [for (a = T) for (g = a[4]) if (isin(g[4], hit)) let(x = (g[1] + g[2]) / 2 - NIP * (n1 + g[3])) for (q = M) if (q[0][1] != "cut" && (add ? q[2] != a[1] : q[2] > a[1]) && within(q, x))
          if (len([for (b = T) if (b[1] == q[2]) 1]) == 0) 1],
        W = [for (a = T) rimwork(a, hit, kind, s, add)])
    (!there || len(stray) > 0 || len(more) > 0 || isin(undef, W)) ? undef : applyrims(recs, T, W, kind, s);
// what one record gets: [pieces that stay sharp, extra wedges], or undef when it can't be drawn
function rimwork(a, hit, kind, s, add) = let(r = a[0], z = a[2], way = a[3], G = a[4], m = len(G), rim = [z, way, kind, s], old = [for (q = r[6]) if (abs(q[0] - z) < 0.01 && q[1] == way) q], opp = [for (q = r[6]) if (abs(q[0] - z) >= 0.01) q[3]],
    before = [for (e = r[12]) if (abs(e[2] - z) < 0.01) e], flat = function(x) tosk(r[3], x),
    // sharp still: not reached now, and not rounded by an earlier fillet
    off = [for (g = G) g[4] > 0 && !isin(g[4], hit) && (len(old) == 0 || len([for (e = before) if (segdist(flat((g[1] + g[2]) / 2), e[0], e[1]) < 0.01) 1]) > 0)],
    round = function(g) G[g][4] > 0 && !off[g],
    // a sharp stretch that meets a rounded one at a corner: the round runs out through the corner, so it is cut there again as one straight edge
    J = [for (g = [0 : m - 1]) if (off[g]) for (e = [0, 1]) let(h = G[g][5 + e]) if (round(h)) let(c = e == 0 ? G[g][8] : G[h][8], P = G[g][10], n = len(P), V = corners(P)[c], u = P[(c + n - 1) % n], v = P[(c + 1) % n], w = P[c], ang = 2 * corner_th(w, u, v), q = e == 0 ? u : v, len1 = norm(q - w), c1 = w + u2(q - w) * min(len1, 2.5 * s))
      (!add || c < 0 || V[0] <= 0 || ang > 150 || ang < 30 || len1 < 2.5 * s) ? undef : [g, e, endwedge(r, e == 0 ? [c1, w, true, true, 90, ang] : [w, c1, true, true, ang, 90], z, way, kind, s)]],
    longer = function(g, e) len([for (j = J) if (j[0] == g && j[1] == e) 1]) > 0 ? 1.2 * s : 0,
    stay = function(x, y, a0 = 0, b0 = 0) let(f = flat(x), t = flat(y), d = u2(t - f)) [f - d * a0, t + d * b0, z, way, s],
    // each sharp piece, and half of the gap beside it, so that the piece put back ends in the open
    stays = [for (g = [0 : m - 1]) let(x = G[g][1], y = G[g][2], c = (x + y) / 2) each off[g] ? [stay(x, y, longer(g, 0), longer(g, 1))] : G[g][4] > 0 ? [] : concat(off[G[g][5]] ? [stay(x, c)] : [], off[G[g][6]] ? [stay(c, y)] : [])])
  (len([for (q = old) if (q != rim) 1]) > 0 || isin(undef, J) || (r[4] > -BIG / 2 && r[5] < BIG / 2 && s + max(concat([0], opp)) > r[5] - r[4] + 0.001)) ? undef : [stays, [for (j = J) j[2]]];
function applyrims(recs, T, W, kind, s) = [for (r = recs) let(i = [for (j = [0 : len(T) - 1]) if (T[j][0][0] == r[0]) j]) len(i) == 0 ? r
  : let(a = T[i[0]], w = W[i[0]], rim = [a[2], a[3], kind, s]) [for (j = [0 : len(r) - 1]) j == 6 ? (isin(rim, r[6]) ? r[6] : concat(r[6], [rim])) : j == 11 ? concat(r[11], w[1]) : j == 12 ? concat([for (e = r[12]) if (abs(e[2] - a[2]) >= 0.01) e], w[0]) : r[j]]];
function upd_named(recs, nm, k, more) = [for (r = recs) r[0] == nm ? upd(r, k, concat(r[k], more)) : r];
// A point on the edge where the side of a cut crosses the flat end of an extrude, running across that end (a slot through a face): one
// straight edge, as far as it goes without a break
function nearcross(name, kind, s, p, recs, recs0) = let(
    C = [for (r = recs0) if (r[1] == "cut" && r[2][0] == "sk") let(z = (p - r[3][0]) * r[3][3]) if (z > r[4] - 0.01 && z < r[5] + 0.01) let(L = loops_of(r)) if (!is_undef(L)) let(o = onloop(L, tosk(r[3], p))) if (len(o) > 0) [r, o[0]]])
  len(C) != 1 ? undef : let(c = C[0][0], P = C[0][1][0], i = C[0][1][1], f = segface(c, P[i], P[(i + 1) % len(P)]), n2 = f[2], ax = c[3][3],
    F = [for (a = recs0) if (a[1] == "add" && abs(a[3][3] * ax) < 0.001 && abs(a[3][3] * n2) < 0.001) for (e = [[a[4], -1], [a[5], 1]])
         if (abs((fromsk(a[3], [0, 0], e[0]) - p) * a[3][3]) < 0.01 && inloops(a, tosk(a[3], p - a[3][3] * e[1] * 0.02 - n2 * 0.02))) [a, a[3][3] * e[1]]])
  len(F) != 1 ? undef : let(a = F[0][0], n1 = F[0][1], o = p - ax * ((p - c[3][0]) * ax),
    lo = max(c[4], min(far(a[10], ax), -far(a[10], -ax)) - 0.01 - c[3][0] * ax), hi = min(c[5], far(a[10], ax) + 0.01 - c[3][0] * ax), A = o + ax * lo, B = o + ax * hi, at = (p - A) * ax / (hi - lo),
    M = reaching(recs0, [[for (j = [0 : 2]) min(A[j], B[j]) - 1], [for (j = [0 : 2]) max(A[j], B[j]) + 1]]))
  is_undef(M) ? undef : let(W = pieces(M, A, B, n1, n2), N = stretches([for (w = W) [w[2], false]]), h = [for (w = [0 : 1 : len(W) - 1]) if (N[w] > 0 && at > W[w][0] - 1e-4 && at < W[w][1] + 1e-4) N[w]])
  len(h) == 0 ? undef : let(I = [for (w = [0 : len(W) - 1]) if (N[w] == h[0]) w], w0 = I[0], w1 = I[len(I) - 1],
    t0 = w0 == 0 ? 0 : (W[w0 - 1][0] + W[w0 - 1][1]) / 2, t1 = w1 == len(W) - 1 ? 1 : (W[w1 + 1][0] + W[w1 + 1][1]) / 2,   // ends in the gap beside it
    more = [for (w = I) let(x = A + (B - A) * (W[w][0] + W[w][1]) / 2 - NIP * (n1 + n2)) for (m = M) if (m[0][1] != "cut" && m[0][0] != a[0] && within(m, x)) 1],
    // an outline in that face that leaves this edge smoothly: the kernel would go on along it
    on = [for (m = M) if (m[0][1] == "cut" && abs(m[0][3][3] * n1) > 0.9999) for (Q = m[1][2]) for (j = [0 : len(Q) - 1]) let(u = fromsk(m[0][3], Q[j]), v = fromsk(m[0][3], Q[(j + 1) % len(Q)]), d = v - u) if (norm(d) > 1e-4 && abs(d * ax) / norm(d) > 0.9659)
      let(g = function(x) norm((x - A) - ax * ((x - A) * ax) - n1 * ((x - A) * n1))) if (min(g(u), g(v)) < 0.02) 1])
  (len(more) > 0 || len(on) > 0) ? undef : upd_named(recs, a[0], 11, [[[o, n1, n2, ax], kind, s, lo + t0 * (hi - lo), lo + t1 * (hi - lo)]]);
// vertical edges of an upright feature: round the corners of its outline
function edgevert(kind, s, A, recs) = let(nm = [for (r = A) r[0]], bare = len([for (r = A) if (!isside(r[1])) 1]) > 0, src = [for (r = recs) if (isin(r[0], nm)) r],
    others = [for (r = recs) if (!isin(r[0], nm) && r[2][0] != "c" && r[2][0] != "k" && r[2][0] != "kk" && !(len(src) == 1 && inside_xy(truebox(r), src[0][10], s))) 1], T = [for (r = src) (r[2][0] == "sk" && abs(r[3][3][2]) > 0.999 && (r[1] == "cut" || (r[1] == "add" && len(others) == 0))) ? roundnode(sktree(r[2][1]), s, SK[r[2][1]][2], kind) : undef])
  len([for (r = src) if (r[1] == "cut" && runsout(r, recs, s)) 1]) > 0 ? "the corners of a cut that runs out of the part"
  : (len(src) == 0 || isin(undef, T)) ? "vertical edges next to other shapes" : [for (r = recs) isin(r[0], nm) ? upd(r, 2, ["t", [for (i = [0 : len(src) - 1]) if (src[i][0] == r[0]) T[i]][0], r[2][1]]) : r];
// how far a record really reaches, cuts too
function truebox(r) = r[1] == "add" || r[1] == "rev" || r[1] == "flare" ? r[10] : ((r[2][0] == "sk" || r[2][0] == "t") && r[1] == "cut") ? wbox(r[3], r[4], r[5], skbb(r[2][0] == "sk" ? r[2][1] : r[2][2]))
  : (r[2][0] == "c" || r[2][0] == "k" || r[2][0] == "kk") ? (let(b = bbp(r[2][1]), h = [r[2][2], r[2][2]] / 2) wbox(r[3], r[4], r[5], [b[0] - h, b[1] + h])) : undef;
function inside_xy(b, a, s) = !is_undef(b) && !is_undef(a) && len([for (j = [0, 1]) if (is_undef(b[0][j]) || is_undef(a[0][j]) || b[0][j] < a[0][j] + s || b[1][j] > a[1][j] - s) 1]) == 0;
// does a cutter end within s of the outside of the part? Then it has no wall there, and rounding it would be wrong
function runsout(r, recs, s) = let(b = truebox(r), A = [for (q = recs) if (q[1] == "add" || q[1] == "rev") q[10]]) is_undef(b) ? false
  : len([for (d = DIRS) if (abs(d[1] * r[3][3]) < 0.001) let(x = far(b, d[1]), y = [for (q = A) let(z = far(q, d[1])) if (!is_undef(z)) z]) if (!is_undef(x) && len(y) > 0 && x > max(y) - 0.01 && x < max(y) + s) 1]) > 0;
// another body that shares the face at one end of r and reaches its edge: the edge is then not r's own
function shares(r, o, n, s) = (o[1] == "add" || o[1] == "rev") && o[0] != r[0] && !is_undef(far(o[10], n)) && abs(far(o[10], n) - far(r[10], n)) < 0.01 && boxmeet(o[10], r[10])
  && len([for (d = DIRS) if (abs(d[1] * n) < 0.001) let(x = far(o[10], d[1]), y = far(r[10], d[1])) if (is_undef(x) || is_undef(y) || x > y - s) 1]) > 0;
function deep(a, b, s) = len([for (j = [0 : 2]) if (min(a[1][j], b[1][j]) - max(a[0][j], b[0][j]) < s) 1]) == 0;
function boxmeet(a, b, g = 0.01) = is_undef(a) || is_undef(b) || len([for (j = [0 : 2]) if (!is_undef(a[0][j]) && !is_undef(b[0][j]) && (a[0][j] > b[1][j] + g || b[0][j] > a[1][j] + g)) 1]) == 0;
// whole rims: flat faces A (frames FA) against all the sides of B, or against everything when B is undef
function edgerim(name, kind, s, A, FA, B, flags, recs, i = 0) = i >= len(A) ? recs
  : let(ff = FA[i], a = recs[recidx(A[i][0], recs)], own = A[i][1] == "floor" || (A[i][1] == "start" && len(a[9]) > 0 && a[9][0] == "shell"), bn = is_undef(B) ? undef : [for (r = B) r[0]],
      trims = [for (j = [recidx(A[i][0], recs) + 1 : 1 : len(recs) - 1]) if (isin(recs[j][1], ["keep", "revkeep"]) || (recs[j][1] == "half" && abs(recs[j][3][3] * ff[3]) < 0.99)) 1],
      done = [for (r = recs) rimon(name, kind, s, r, a, ff, own, is_undef(bn) ? undef : isin(r[0], bn) || isin(r[0], [for (n = bn) str(n, "#cs")]), is_undef(bn) ? "" : [for (q = B) if (q[0] == r[0]) q[1]][0], flags)],
      no = [for (d = done) if (is_string(d)) d], hit = [for (j = [0 : 1 : len(recs) - 1]) if (is_list(done[j])) recs[j][0]],
      miss = [for (n = is_undef(bn) ? [A[i][0]] : bn) if (!isin(n, hit)) n],
      halfcut = a[1] == "add" && sameaxis(a[3], ff) && abs((ff[0] - a[3][0]) * a[3][3] - (ff[3] * a[3][3] > 0 ? a[5] : a[4])) > 0.01)
    len(trims) > 0 ? "the outline was trimmed by a later cut" : halfcut && (is_undef(bn) || isin(a[0], bn)) ? edgecutoff(name, kind, s, A, FA, B, flags, recs, i)
    : len([for (j = [0 : len(recs) - 1]) if (is_list(done[j]) && done[j][0] == "same" && recs[j][1] == "add" && sameaxis(recs[j][3], ff) && max([for (v = ff[3]) abs(v)]) > 0.9999)
        for (o = recs) if (shares(recs[j], o, ff[3], s) && !(isin(o[0], hit) && deep(o[10], recs[j][10], s))) 1]) > 0 ? "another feature shares that face up to its edge"
    : (own && runsout(a, recs, s)) ? "the floor of a cut that runs out of the part"
    : len(no) > 0 ? no[0] : len(miss) > 0 ? str("where ", A[i][0], " meets ", miss[0])
    : let(chg = [for (j = [0 : len(recs) - 1]) (is_list(done[j]) && done[j][0] == "same") ? done[j][1] : recs[j]], add = [for (d = done) if (is_list(d) && d[0] == "new") each d[1]])
      edgerim(name, kind, s, A, FA, B, flags, concat(chg, add), i + 1);
// the face was moved by cut(above:) or cut(below:): shorten the body to it first
function edgecutoff(name, kind, s, A, FA, B, flags, recs, i) = let(k = recidx(A[i][0], recs), a = recs[k], t = (FA[i][0] - a[3][0]) * a[3][3])
  edgerim(name, kind, s, A, FA, B, flags, [for (j = [0 : len(recs) - 1]) j == k ? upd(a, FA[i][3] * a[3][3] > 0 ? 5 : 4, t) : recs[j]], i);
// what one record gets: undef nothing, ["same", record], ["new", records], or words
function rimon(name, kind, s, r, a, ff, own, want, how, flags) = let(fr = r[3], ax = sameaxis(fr, ff), t = (ff[0] - fr[0]) * fr[3], way = ff[3] * fr[3] > 0 ? 1 : -1, named = r[0] == a[0], free = is_undef(want),
    cvx = !isin("concave", flags), ccv = !isin("convex", flags), rim = [t, way, kind, s])
  want == false || r[1] == "half" ? undef
  : r[1] == "revcut" || r[1] == "keep" || r[1] == "revkeep" ? (want == true ? "the sides of a turned or outside cut" : undef)
  : r[1] == "cut" ? (
      own ? (named && (free || want) ? (r[2][0] != "sk" && r[2][0] != "c" && r[2][0] != "t" && !(len(r[9]) > 0 && r[9][0] == "shell" && r[9][1] != 0 && len(r[2][3]) == 0 && len(r[6]) == 0)) || len([for (q = r[6]) if (abs(q[3]) + s > r[5] - r[4]) 1]) > 0 ? "the floor of a cone, or two edges that meet" : ["same", upd(r, 6, concat(r[6], [len(r[9]) > 0 && r[9][0] == "shell" && r[9][1] > 0 ? [r[5], 1, kind, s, 1] : [r[4], -1, kind, s, 1]]))] : undef)
      : ax ? ((way > 0 ? t <= r[5] + 0.01 && t > r[4] + 0.01 : t >= r[4] - 0.01 && t < r[5] - 0.01) ?
          ((r[2][0] == "k" || r[2][0] == "kk") ? (boxmeet(truebox(r), a[10]) && abs(t) < 0.01 ? "the rim of a countersink" : undef) : cvx ? ["same", upd(r, 6, concat(r[6], [rim]))] : undef) : undef)
      : want == true ? "a cut that goes through the face sideways" : let(b = truebox(r)) (boxmeet(b, a[10], -0.01) && !is_undef(b) && abs(max([for (j = [0 : 2]) abs(ff[3][j])]) - 1) < 1e-4 && far(b, ff[3]) > ff[0] * ff[3] + 0.01 && -far(b, -ff[3]) < ff[0] * ff[3] - 0.01) ? "a cut crosses that face" : undef)
  : r[1] == "add" ? (
      ax ? let(top = way > 0 ? r[5] : r[4], bot = way > 0 ? r[4] : r[5])
        abs(t - top) < 0.01 ? (cvx && (named || want == true || free) ? ["same", upd(r, 6, concat(r[6], [rim]))] : undef)
        : (way * (top - t) > 0.01 && way * (t - bot) > -0.01 && !named) ? ((!ccv || !boxmeet(truebox(r), a[10])) ? undef : flare(name, kind, s, r[2], fr, t, way, a, ff))
        : undef
      : named ? (cvx ? let(w = sidefacewedges(r, ff, kind, s)) is_undef(w) ? "all round a side face" : ["same", upd(r, 11, concat(r[11], w))] : undef)
      : (!ccv || (free && !boxmeet(r[10], a[10]))) ? undef
      : let(x = crossing(r, ff, s)) (free && x == 0) ? undef : !is_list(x) ? "where two shapes meet at a slope or a curve"
        : (how == "sides" || how == "side") ? "along some sides of a feature" : flare(name, kind, s, ["pp", x], ff, 0, 1, a, ff))
  : r[1] == "rev" ? (let(ra = r[9][0] == "x" ? fr[1] : fr[2], hit = abs(ff[3] * ra) > 0.9999, q = (hit && named) ? revrim(r, ff, kind, s) : undef)
      named ? (is_undef(q) ? "the rim of this turned shape" : ["same", q]) : want == true || boxmeet(r[10], a[10]) ? "where a turned shape meets it" : undef)
  : undef;
// a rounded or beveled foot where a feature stands on a flat face, cut off at the edge of that face
function flare(name, kind, s, prof, fr, t, way, a, ff) = let(foot = sameaxis(a[3], ff) && a[1] == "add" ? [a[2], a[3]] : a[1] == "add" ? sideface(a, ff) : undef)
  is_undef(foot) ? "where a feature meets a turned or slanted face"
  : let(soft = sameaxis(a[3], ff) ? softrim(a, ff) : 0, over = soft > 0 && footreaches(prof, fr, s, a, soft))
    ["new", [[name, "flare", prof, fr, way > 0 ? t - 0.005 : t - s, way > 0 ? t + s : t + 0.005, [[t, -way, kind, s]], 0, false, over ? [["in", foot[0], soft], foot[1], "over"] : foot, [[undef, undef, undef], [undef, undef, undef]], []]]];
// The rim of that face may be rounded or beveled already. The kernel then rolls the foot down over it, which this reader can't draw, so the
// foot stops where the rounding begins, with a note. softrim: how far in the rounding comes. footreaches: does the foot get that far?
function softrim(a, ff) = let(t = (ff[0] - a[3][0]) * a[3][3], way = ff[3] * a[3][3] > 0 ? 1 : -1) max(concat([0], [for (m = a[6]) if (m[2] < 3 && m[1] == way && abs(m[0] - t) < 0.01) m[3]],
  [for (w = a[11]) if (max(w[0][1] * ff[3], w[0][2] * ff[3]) > 0.9999 && abs((w[0][0] - ff[0]) * ff[3]) < 0.01) w[2]]));
function footreaches(prof, fr, s, a, soft) = let(L = loops_of([0, 0, prof]), O = loops_of(a)) is_undef(L) || is_undef(O) ? true
  : len([for (P = L) let(D = vdirs(P)) for (i = [0 : len(P) - 1]) let(q = tosk(a[3], fromsk(fr, is_undef(D[i]) ? P[i] : P[i] - D[i] * s))) if (!inloops(a, q) || min([for (U = O) for (j = [0 : len(U) - 1]) segdist(q, U[j], U[(j + 1) % len(U)])]) < soft + 0.01) 1]) > 0;
// the rectangle that a side of an extrude makes in its own plane: [profile, frame]
function sideface(a, ff) = let(sg = facesegs(a, ff)) (is_undef(sg) || len(sg) != 1) ? undef : let(P = [for (q = [[0, 4], [1, 4], [1, 5], [0, 5]]) tosk(ff, fromsk(a[3], sg[0][q[0]], a[q[1]]))]) [["pp", P], ff];
// sides of a record's outline that lie in the plane ff, as [start, end, start is a sharp corner, end is, angle inside at the start, at the end]
function facesegs(r, ff) = let(L = loops_of(r)) is_undef(L) ? undef : [for (P = L) let(n = len(P), V = corners(P)) for (i = [0 : n - 1]) let(j = (i + 1) % n, p = P[i], q = P[j], f = segface(r, p, q))
    if (abs((fromsk(r[3], p) - ff[0]) * ff[3]) < 0.005 && abs((fromsk(r[3], q) - ff[0]) * ff[3]) < 0.005 && f[2] * ff[3] > 0.9999) [p, q, V[i][2] && V[i][0] > 0, V[j][2] && V[j][0] > 0, 2 * corner_th(p, P[(i + n - 1) % n], q), 2 * corner_th(q, p, P[(j + 1) % n]), n]];
function runout(s, ang) = ang > 90.01 ? s * tan(ang - 90) + 0.01 : 0.01;
// the sliver along one side at the end t of an extrude
function endwedge(r, sg, t, way, kind, s) = (!sg[2] || !sg[3]) ? undef : let(d = u2(sg[1] - sg[0])) [[fromsk(r[3], sg[0], t), r[3][1] * d[1] - r[3][2] * d[0], way * r[3][3], r[3][1] * d[0] + r[3][2] * d[1]], kind, s, -runout(s, sg[4]), norm(sg[1] - sg[0]) + runout(s, sg[5])];
// the sliver along the corner between two sides of an extrude, both flat
function cornerwedge(r, p, n1, n2, kind, s) = abs(n1 * n2) > 0.001 ? undef : [[fromsk(r[3], p), n1, n2, r[3][3]], kind, s, r[4] - 0.01, r[5] + 0.01];
function sidefacewedges(r, ff, kind, s) = let(sg = facesegs(r, ff)) (is_undef(sg) || len(sg) != 1 || !sg[0][2] || !sg[0][3] || abs(sg[0][4] - 90) > 0.1 || abs(sg[0][5] - 90) > 0.1) ? undef
  : let(g = sg[0], d = u2(g[1] - g[0]), e = r[3][1] * d[0] + r[3][2] * d[1]) [endwedge(r, g, r[4], -1, kind, s), endwedge(r, g, r[5], 1, kind, s), cornerwedge(r, g[0], ff[3], -e, kind, s), cornerwedge(r, g[1], ff[3], e, kind, s)];
// the outline in which an extrude that stands across ff passes through that plane (a rectangle in ff's axes): 0 when it does not, undef when its sides lean there
function crossing(r, ff, s) = let(L = loops_of(r)) is_undef(L) ? undef : let(h = function(p) (fromsk(r[3], p) - ff[0]) * ff[3],
    C = [for (P = L) for (i = [0 : len(P) - 1]) let(p = P[i], q = P[(i + 1) % len(P)], lo = min(h(p), h(q)), hi = max(h(p), h(q))) if (lo < s - 0.001 && hi > 0.01 && hi - lo > 1e-4) [p, q, lo, hi]])
  len(C) == 0 ? 0 : (abs(r[3][3] * ff[3]) > 0.0001 || len(C) != 2 || len([for (c = C) if (c[2] > 0.01 || c[3] < s - 0.001 || abs(u3(fromsk(r[3], c[0]) - fromsk(r[3], c[1])) * ff[3]) < 0.99999) 1]) > 0) ? undef
  : let(Q = [for (c = [[0, 4], [1, 4], [1, 5], [0, 5]]) tosk(ff, fromsk(r[3], C[c[0]][0], r[c[1]]))]) area2(Q) > 0 ? Q : [for (i = [3 : -1 : 0]) Q[i]];
// the flat ends of a turned shape: round the corners of the outline that turns
function revrim(r, ff, kind, s) = let(x = r[9][0] == "x", L = loops_of(r), q = tosk(r[3], ff[0]), t = x ? q[0] : q[1], c = x ? 0 : 1)
  (is_undef(L) || len(L) != 1 || len([for (p = L[0]) if (abs(p[c] - t) < 0.005) 1]) != 2) ? undef
  : let(P = L[0], n = len(P), V = corners(P), I = [for (i = [0 : n - 1]) if (abs(P[i][c] - t) < 0.005 && abs(P[i][1 - c] - r[9][1]) > 0.005) i],
      w = function(i) kind == 1 ? s / tan(corner_th(P[i], P[(i + n - 1) % n], P[(i + 1) % n])) : s,
      bad = [for (i = I) let(h = (i + n - 1) % n, j = (i + 1) % n) if (!V[i][2] || w(i) > 0.998 * min(V[i][1], V[h][1]) || (isin(j, I) && w(i) + w(j) > 0.998 * V[i][1])) 1])
    (len(I) == 0 || len(bad) > 0) ? undef
    : upd(r, 2, ["pp", [for (i = [0 : n - 1]) each !isin(i, I) ? [P[i]] : let(a = P[(i + n - 1) % n], b = P[(i + 1) % n]) kind == 1 ? corner_pts(P[i], a, b, w(i)) : [P[i] + u2(a - P[i]) * s, P[i] + u2(b - P[i]) * s]]]);
// single edges: each flat face of A against each flat face or side of B, or the one nearest to a point
function edgepairs(name, kind, s, A, FA, B, near, flags, recs) = let(FB = [for (r = B) isflat(r[1]) || r[1] == "piece" ? facefr(r[2], recs) : 0])
  isin(undef, FB) ? "can't find that side" : (!is_undef(near) && (len(A) > 1 || len(B) > 1)) ? "near: with more than one face"
  : pairstep(name, kind, s, [for (i = [0 : len(A) - 1]) for (j = [0 : len(B) - 1]) [A[i][0], FA[i], B[j][0], FB[j]]], near, flags, recs);
function pairstep(name, kind, s, Q, near, flags, recs, i = 0) = i >= len(Q) ? recs : let(r = pair1(name, kind, s, Q[i][0], Q[i][1], Q[i][2], Q[i][3], near, flags, recs)) is_string(r) ? r : pairstep(name, kind, s, Q, near, flags, r, i + 1);
function swapin(recs, k, r) = [for (j = [0 : len(recs) - 1]) j == k ? r : recs[j]];
function pair1(name, kind, s, na, fa, nb, fb, near, flags, recs) = let(ka = recidx(na, recs), kb = recidx(nb, recs), a = recs[ka], b = recs[kb])
  (na == nb && a[1] == "cut" && a[4] > -BIG / 2 && fb != 0 && fa[3] * a[3][3] > 0.9999 && abs((fa[0] - a[3][0]) * a[3][3] - a[4]) < 0.01) ? (   // one inside edge on the floor of a pocket
      let(sg = facesegs(a, fb), w = is_undef(sg) ? [] : [for (g = sg) endwedge(a, g, a[4], -1, kind, s)]) (len(w) == 0 || isin(undef, w)) ? "one edge of a pocket's floor" : swapin(recs, ka, upd(a, 11, concat(a[11], w))))
  : (a[1] != "add" || (b[1] != "add" && fb != 0)) ? "one edge of a cut or a turned shape"
  : fb == 0 ? (   // near: a point, among all the sides of b
      (b[1] != "add" || !sameaxis(b[3], fa)) ? "one edge of a cut, picked by near:"
      : let(t = (fa[0] - b[3][0]) * b[3][3], way = fa[3] * b[3][3] > 0 ? 1 : -1, L = loops_of(b), g = is_undef(L) ? undef : nearseg(L, tosk(b[3], near)))
        abs(t - (way > 0 ? b[5] : b[4])) > 0.01 ? "where two shapes meet, picked by near:" : is_undef(g) ? "a curved edge picked by near:"
        : pair1(name, kind, s, nb, fa, nb, let(f = segface(b, g[0], g[1])) dirframe(f[2], f[1]), undef, flags, recs))
  : na == nb ? (let(ea = sameaxis(a[3], fa), eb = sameaxis(a[3], fb), f1 = ea ? fa : fb, f2 = ea ? fb : fa, t = (f1[0] - a[3][0]) * a[3][3], way = f1[3] * a[3][3] > 0 ? 1 : -1)
      ea && eb ? "two faces that do not meet"
      : (ea || eb) ? (let(sg = facesegs(a, f2))
          (is_undef(sg) || len(sg) == 0) ? "can't find that side" : abs(t - (way > 0 ? a[5] : a[4])) > 0.01 ? "after a cut moved that face"
          : let(w = [for (g = sg) endwedge(a, g, t, way, kind, s)]) isin(undef, w) ? "one side that runs on round a curve or into an inside corner" : pairothers(swapin(recs, ka, upd(a, 11, concat(a[11], w))), ka, fa, fb, kind, s))
      : let(ga = facesegs(a, fa), gb = facesegs(a, fb), c = [for (x = ga) for (y = gb) each concat(norm(x[1] - y[0]) < 0.005 ? [[x[1], x[3]]] : [], norm(x[0] - y[1]) < 0.005 ? [[x[0], x[2]]] : [])], w = len(c) == 1 && c[0][1] ? cornerwedge(a, c[0][0], fa[3], fb[3], kind, s) : undef)
        is_undef(w) ? (len(c) == 1 && !c[0][1] && isinside(a, c[0][0]) ? fillcorner(name, kind, s, a, cornerof(a, c[0][0]), recs) : "can't find the corner between those sides") : pairothers(swapin(recs, ka, upd(a, 11, concat(a[11], [w]))), ka, fa, fb, kind, s))
  : let(sq = max([for (v = fa[3]) abs(v)]) > 0.9999 && max([for (v = fb[3]) abs(v)]) > 0.9999 && abs(fa[3] * fb[3]) < 0.0001, da = fa[0] * fa[3], db = fb[0] * fb[3])
    !sq ? "where two features meet at a slope"
    : let(ab = far(a[10], fb[3]) - db, ba = far(b[10], fa[3]) - da, e = cross(fa[3], fb[3]), lo = max(-far(a[10], -e), -far(b[10], -e)), hi = min(far(a[10], e), far(b[10], e)), c0 = fa[3] * da + fb[3] * db)
      (!is_num(ab) || !is_num(ba) || hi - lo < 0.01) ? "where two features meet"
      : (ab < 0.01 && ba < 0.01) ? (   // an outside edge that both share, or that one of them has and the other lies in
          isin("concave", flags) ? "where two features meet"
          : let(W = [for (r = [a, b]) (abs(far(r[10], fa[3]) - da) < 0.01 && abs(far(r[10], fb[3]) - db) < 0.01) ? facewedge(r, fa, fb, kind, s) : 0])
            (isin(undef, W) || (W[0] == 0 && W[1] == 0)) ? "where two features meet"
            : [for (j = [0 : len(recs) - 1]) let(w = j == ka ? W[0] : j == kb ? W[1] : 0) w == 0 ? recs[j] : upd(recs[j], 11, concat(recs[j][11], w))])
      : (ab > 0.01 && ba > 0.01 && !isin("convex", flags) && far(a[10], fa[3]) - da < 0.01 && far(b[10], fb[3]) - db < 0.01 && !is_undef(sideok(a, fa)) && !is_undef(sideok(b, fb))) ?   // an inside corner: fill it
        concat(recs, [rec(name, "add", ["pp", concat([[s, -0.01], [s, 0]], kind == 2 ? [] : [for (i = [1 : 11]) [s, s] + s * [cos(270 - 7.5 * i), sin(270 - 7.5 * i)]], [[0, s], [-0.01, s], [-0.01, -0.01]])], [c0, fa[3], fb[3], e], lo, hi, [], [[0, 0], [s, s]])])
      : "where two features meet";
// bodies that lie in both faces of the edge as well are one solid with it there
function pairothers(recs, ka, fa, fb, kind, s) = let(W = [for (j = [0 : len(recs) - 1]) let(r = recs[j]) (j != ka && r[1] == "add" && boxmeet(r[10], recs[ka][10]) && onface(r, fa) && onface(r, fb)) ? facewedge(r, fa, fb, kind, s) : 0])
  isin(undef, W) ? "another feature shares that edge" : [for (j = [0 : len(recs) - 1]) W[j] == 0 ? recs[j] : upd(recs[j], 11, concat(recs[j][11], W[j]))];
function onface(r, f) = max([for (v = f[3]) abs(v)]) > 0.9999 && !is_undef(far(r[10], f[3])) && abs(far(r[10], f[3]) - f[0] * f[3]) < 0.01;
function facewedge(r, fa, fb, kind, s) = let(ea = sameaxis(r[3], fa), eb = sameaxis(r[3], fb), f1 = ea ? fa : fb, f2 = ea ? fb : fa)
  (ea || eb) ? (let(sg = facesegs(r, f2), way = f1[3] * r[3][3] > 0 ? 1 : -1, w = [for (g = is_undef(sg) ? [] : sg) endwedge(r, g, way > 0 ? r[5] : r[4], way, kind, s)]) (len(w) == 0 || isin(undef, w)) ? undef : w)
  : let(ga = facesegs(r, fa), gb = facesegs(r, fb), c = (is_undef(ga) || is_undef(gb)) ? [] : [for (x = ga) for (y = gb) each concat(norm(x[1] - y[0]) < 0.005 ? [x[1]] : [], norm(x[0] - y[1]) < 0.005 ? [x[0]] : [])]) len(c) == 1 ? [cornerwedge(r, c[0], fa[3], fb[3], kind, s)] : undef;
// is that face one full rectangle or a flat end? Otherwise the length of an inside corner on it is not known
function sideok(r, ff) = sameaxis(r[3], ff) ? 1 : let(sg = facesegs(r, ff)) (is_undef(sg) || len(sg) != 1) ? undef : 1;
function fstep(st) = let(k = st[0], recs = st[1], frms = st[2], w = st[3], er = st[4], s = S[k])
  s[0] == "frame" ? (let(m = mkplace(s[2], recs)) [k + 1, recs, is_undef(m) ? frms : concat(frms, [[s[1], m]]), w, er])
  : s[0] == "feat" ? (let(c = s[2])
      c[0] != "c" ? [k + 1, recs, frms, w, concat(er, [str(s[1], ": not a feature")])]
      : (c[1] == "fillet" || c[1] == "chamfer") ? (let(r = mkedge(s[1], c[1] == "fillet" ? 1 : 2, c[2], recs)) [k + 1, r[0], frms, concat(w, r[1]), er])
      : (let(r = (c[1] == "mirror" || c[1] == "repeat" || c[1] == "spin") ? mkcopy(s[1], c[1], c[2], recs) : mkfeat(s[1], c[1], c[2], recs, frms))
          [k + 1, concat(recs, r[0]), frms, concat(w, r[1]), concat(er, r[2])]))
  : [k + 1, recs, frms, w, er];
FS = [for (st = [0, [], [], [], []]; st[0] <= len(S); st = fstep(st)) if (st[0] == len(S)) st][0];
// What a later cut takes away completely isn't drawn at all, and neither is a cut that reaches no solid: a part can hold a box, its lid and its
// latch, each in its own spot, and keep one of them at the end.
function ptbox(P) = [[for (j = [0 : 2]) min([for (p = P) p[j]])], [for (j = [0 : 2]) max([for (p = P) p[j]])]];
function reach(r) = let(f = r[3]) len([for (m = r[6]) if (m[2] == 3) 1]) > 0 ? undef
  : (r[1] == "addv" || r[1] == "cutv") ? ptbox([for (q = r[2][1][0][0]) f[0] + f[1] * q[0] + f[2] * q[1] + f[3] * q[2]])
  : (r[1] == "revcut" && r[2][0] == "sk") ? (let(b = revbb(skbb(r[2][1]), r[9][0], r[9][1]), k = r[9][0] == "x" ? 1 : 0, h = (b[1][k] - b[0][k]) / 2) wbox(f, -h, h, b))
  : (r[1] == "keep" && r[2][0] == "sk") ? wbox(f, r[4], r[5], skbb(r[2][1])) : r[1] == "half" ? undef : truebox(r);
function gone(b, r) = is_undef(b) ? false : r[1] == "half" ? (let(o = r[3][0], n = r[3][3], at = function(up) [for (j = [0 : 2]) (n[j] > 0) == up ? b[1][j] : b[0][j]])
    len([for (j = [0 : 2]) if (!is_num(b[0][j]) || !is_num(b[1][j])) 1]) == 0 && (at(false) - o) * n > r[4] + 0.01 && (at(true) - o) * n < r[5] - 0.01)
  : r[1] == "keep" ? !boxmeet(reach(r), b, 0.05) : false;
function pruned(R) = let(H = [for (i = [0 : 1 : len(R) - 1]) if (R[i][1] == "half" || R[i][1] == "keep") i]) len(H) == 0 ? R
  : let(B = [for (r = R) reach(r)], G = [for (i = [0 : 1 : len(R) - 1]) rkind(R[i]) == 1 && len([for (h = H) if (h > i && gone(B[i], R[h])) 1]) > 0],
      out = [for (i = [0 : 1 : len(R) - 1]) if (!G[i] && (rkind(R[i]) != 2 || is_undef(B[i]) || len([for (j = [0 : 1 : i - 1]) if (rkind(R[j]) == 1 && !G[j] && boxmeet(B[i], B[j], 0.05)) 1]) > 0)) R[i]])
    len([for (r = out) if (rkind(r) == 1) 1]) == 0 ? R : out;
R = pruned(FS[1]);
HASPART = len([for (s = S) if (s[0] == "part") 1]) > 0;
VERSION = [for (s = S) if (s[0] == "version") s[1]][0];
COLOR = [for (s = S) if (s[0] == "color") s[1]][0];
NAME = [for (s = S) if (s[0] == "part") s[1]][0];
ERR = concat(
  len([for (s = S) if (s[0] == "assembly") 1]) > 0 ? ["This is an assembly. Paste one part at a time."] : [],
  !HASPART ? ["No part found. Copy the whole part from Claude and paste it in."] : [],
  (HASPART && len([for (r = R) if (r[1] == "add" || r[1] == "rev" || r[1] == "addv") 1]) == 0 && len(FS[4]) == 0) ? ["Nothing to draw: no extrude or revolve was read."] : [],
  len(BADSIZES) > 0 ? [str("parameters: nothing is called ", BADSIZES[0])] : [],
  NUMERR, len(NUMERR) > 0 ? [for (e = FS[4]) if (len([for (b = NUMBAD) if (startsw(e, str(b[0], ": "))) 1]) == 0) e] : FS[4]);
WARN = concat(FS[3],
  TEXTS > 0 ? ["Lettering without font: is drawn in bold print here, not as a thin line. Ask for font: sans, bold, serif or mono."] : [],
  (is_num(VERSION) && VERSION != 3 && VERSION != 2) ? [str("Written for Partdown 2 and 3. This says ", VERSION, ".")] : []);
// The loop back to the AI: the plate carries a request the user can screenshot and send to whoever wrote the part.
CAN = ["It can draw: rect circle ellipse slot polygon ngon", "gear, path (line, arc, spline), stroke, text with font:,", "joined with + - &; extrude, cut, revolve, hole, rib,", "loft, sweep, tube, thread, shell, lip, split,", "and mirror, repeat or spin of features;", "fillet or chamfer where a flat end meets the sides.", "One part, no assembly. Keep the shape and sizes", "and tell me what you had to change."];
PNAME = is_undef(NAME) ? "this part" : str("\"", NAME, "\"");
NUMONLY = len(NUMERR) > 0 && len(ERR) == len(NUMERR);   // the text is fine, a number in it isn't
ASK_ERR = concat(wrap1(NUMONLY ? str("Fix the numbers in ", PNAME, ". These don't work:") : str("Rewrite ", PNAME, " so the Partdown Reader on MakerWorld can draw it. It could not read:"), 46),
  [for (e = ERR) each wrap1(str("- ", e), 46)], NUMONLY ? [] : CAN);
FIXABLE = len(FS[3]) > 0;   // only notes about the shape itself; the font and comment notes have nothing to rewrite
ASK_WARN = concat(wrap1(str("Rewrite ", PNAME, " so the Partdown Reader on MakerWorld draws it exactly. It left these as they are:"), 60), [for (w = FS[3]) each wrap1(str("- ", w), 60)], ["Round the sketch corners instead (corner:, round),", "put the fillet where a flat end meets the sides,", "and put edges that meet in one fillet."]);
echo(str("PARTDOWN READER ", READER_VERSION));
for (e = ERR) echo(str("PARTDOWN ERROR ", e));
if (len(ERR) > 0) for (l = ASK_ERR) echo(str("PARTDOWN ASK ", l));
if (len(ERR) == 0 && FIXABLE) for (l = ASK_WARN) echo(str("PARTDOWN ASK ", l));
for (w = WARN) echo(str("PARTDOWN WARNING ", w));
if (COMMENTS > 0 && BREAKS == 0) echo("PARTDOWN NOTE Comments were found with no line breaks, and their ends were worked out.");   // 188 public parts with comments drew right, none was misread
echo(str("PARTDOWN READ ", NAME, ": ", len(E), " sizes, ", len(SK), " sketches, ", len(R), " steps"));

// ---------------------------------------------------------------- drawing
function qs(v) = len(v) <= 1 ? v : let(p = v[floor(len(v) / 2)]) concat(qs([for (x = v) if (x < p) x]), [for (x = v) if (x == p) x], qs([for (x = v) if (x > p) x]));
function uniq(v) = [for (i = [0 : len(v) - 1]) if (i == 0 || v[i] - v[i - 1] > 1e-6) v[i]];
// smooth: a round is 6 slopes of 15 degrees (under 0.01 r off a true round), a bevel is one. steps: as many as rim_step asks
function rimn(r) = r[2] == 3 ? (rims == "steps" ? 24 : 1) : rims == "steps" ? (r[2] == 1 ? max(3, min(24, ceil(1.5708 * r[3] / rim_step))) : max(2, min(24, ceil(r[3] / rim_step)))) : (r[2] == 1 ? 6 : 1);
// a round rim is cut into equal angles, so its steps are small where the surface turns fastest
function rimd(r, k, n) = r[2] == 1 ? r[3] * (1 - sin(90 * k / n)) : r[3] * k / n;
function seg(r) = 4 * ceil(max(32, min(abs(r) > 200 ? 2 * circle_sides : circle_sides, 2 * PI * abs(r) / 0.25)) / 4);
function zlist(a, b, rims) = uniq(qs(concat([a, b], [for (r = rims) let(n = rimn(r)) for (k = [0 : n]) let(z = r[0] - r[1] * rimd(r, k, n)) if (z > a && z < b) z])));
function inset1(r, z) = let(d = r[1] * (r[0] - z)) (d < 0 || d > r[3] + (r[2] == 3 ? 1e-3 : 0)) ? 0 : r[2] == 3 ? d * r[5] : r[2] == 1 ? r[3] - sqrt(max(0, r[3] * r[3] - (r[3] - d) * (r[3] - d))) : r[3] - d;
function inset(rims, z, m = 0) = let(v = [for (r = rims) if ((r[4] == 1 ? 1 : 0) == m) inset1(r, z)]) len(v) == 0 ? 0 : max(v);
function mat(fr) = let(o = fr[0], u = fr[1], v = fr[2], n = fr[3]) [[u[0], v[0], n[0], o[0]], [u[1], v[1], n[1], o[1]], [u[2], v[2], n[2], o[2]], [0, 0, 0, 1]];
module prof(r) {
  p = r[2];
  if (p[0] == "sk") for (s = SK[p[1]][4]) sh(s[1], SK[p[1]][2]);
  else if (p[0] == "t") sh(p[1], SK[p[2]][2]);
  else if (p[0] == "pp") polygon(sn(p[1]));
  else if (p[0] == "un") { prof(upd(r, 2, p[1])); offset(delta = 0.001) slice_of_others(p[2], p[3]); }
  else if (p[0] == "in") { if (len(p) > 3) { moved_in(p[2], p[4]) prof(upd(r, 2, p[1])); for (q = p[3]) polygon(q); } else offset(r = -p[2], $fn = 96) prof(upd(r, 2, p[1])); }
  else if (p[0] == "both") intersection() { prof(upd(r, 2, p[1])); prof(upd(r, 2, p[2])); }
  else if (p[0] == "ring") difference() { moved_in(p[2], p[4]) prof(upd(r, 2, p[1])); moved_in(p[3], p[4]) prof(upd(r, 2, p[1])); }
  else if (p[0] == "c") for (q = p[1]) translate(q) circle(d = p[2], $fn = seg(p[2] / 2));
}
// the inside of a wall: behind an inside corner it is sharp, or round with inside: round
module moved_in(w, soft) { if (soft) offset(r = -w, $fn = 96) children(); else offset(delta = -w) children(); }
// A slab along the frame's out direction. Where a rim is rounded or beveled the slab is cut into a few bands, and each
// band is a true slope between its two outlines (roof() gives the slope; MakerWorld's OpenSCAD has it). grow -1 for a
// body, 1 for a cutter. With rims = "steps" each band is a flat step instead, as before.
module flat2(r, e1) { e = e1 + ((HAIR > 1 && r[1] == "cut") ? 0.002 * HAIR : 0); if (abs(e) > 1e-4) { if (r[1] == "flare") offset(r = e, $fn = 96) prof(r); else offset(delta = e) prof(r); } else prof(r); }
// from offset ea at the bottom to eb at the top, the outline getting smaller upward (inside), or a cutter's complement doing so
module ramp_up(r, inside, ea, eb, h) {
  if (inside) intersection() { translate([-BIG, -BIG, 0]) cube([2 * BIG, 2 * BIG, h]); scale([1, 1, h / (ea - eb)]) roof(method = "voronoi") flat2(r, ea); }
  else difference() { linear_extrude(h) flat2(r, ea);
    scale([1, 1, h / (ea - eb)]) roof(method = "voronoi") offset(delta = -eb) difference() { offset(delta = ea + 5) prof(r); prof(r); } }
}
// Most slabs with a rounded, beveled or drafted rim are one skin over a stack of rings: every ring is the outline with its sides moved in or
// out. roof() gives the same shape but is slow, so it is kept for outlines where a moved side would run into another part of the outline.
// A state of an outline on its way in or out: [how far it has moved, points, the way each side faces, how each point goes on, which point each
// first point has become, how far until sides vanish, which sides vanish then], or undef where it turns back on itself
function waystate(t, Q, N, M, g) = let(m = len(Q), D = m < 3 ? [undef] : [for (i = [0 : m - 1]) let(a = N[(i + m - 1) % m], b = N[i], c = a * b) c < -0.9 ? undef : g * (a + b) / (1 + c)]) isin(undef, D) ? undef
  : let(X = [for (i = [0 : m - 1]) let(j = (i + 1) % m, d = [N[i][1], -N[i][0]], k = (D[j] - D[i]) * d) k < -1e-9 ? max(0, (Q[i] - Q[j]) * d / k) : 1e9], x = min(X)) [t, Q, N, D, M, t + x, [for (v = X) v <= x + 0.02]];
// the sides that vanish are left out, and the sides beside them meet
function wayon(s, g) = let(m = len(s[1]), x = s[5] - s[0], Q = [for (i = [0 : m - 1]) s[1][i] + s[3][i] * x], S = [for (i = [0 : m - 1]) if (!s[6][i]) i], n = len(S)) n < 3 ? undef
  : waystate(s[5], [for (h = [0 : n - 1]) let(a = S[(h + n - 1) % n], b = S[h], A = Q[(a + 1) % m], B = Q[b], c = s[2][a], d = s[2][b], den = cross(c, d))
        (a + 1) % m == b ? B : abs(den) > 0.02 ? A + [c[1], -c[0]] * cross(B - A, [d[1], -d[0]]) / den : (A + B) / 2], [for (i = S) s[2][i]],
      let(W = concat([for (v = [0 : S[0]]) 0], [for (h = [1 : n - 1]) for (v = [S[h - 1] + 1 : S[h]]) h], [for (v = [S[n - 1] + 1 : 1 : m - 1]) 0])) [for (v = s[4]) W[v]], g);
// the states from where it is to e, or undef when it can't get there
function way(Q, N, e) = abs(e) < 1e-4 ? [waystate(0, Q, N, [for (i = [0 : len(Q) - 1]) i], 1)] : let(g = sign(e), W = [for (s = waystate(0, Q, N, [for (i = [0 : len(Q) - 1]) i], g), k = 0; k < 42 && (k == 0 || !is_undef(s)); s = is_undef(s) || s[5] >= abs(e) ? undef : wayon(s, g), k = k + 1) s], z = W[len(W) - 1])
  is_undef(z) || z[5] < abs(e) ? undef : W;
function wayat(W, e) = let(t = abs(e), s = W[len([for (s = W) if (s[0] <= t + 1e-9) 1]) - 1]) [for (i = [0 : len(s[1]) - 1]) s[1][i] + s[3][i] * (t - s[0])];
function waymap(W, e) = W[len([for (s = W) if (s[0] <= abs(e) + 1e-9) 1]) - 1][4];
// Is an outline P that was moved by e right? No point may come nearer than e to any of its sides, and where sides vanished the point must be at e
function wayok(W, P, e) = abs(e) < 1e-4 || (let(Q = wayat(W, e), M = waymap(W, e), t = abs(e), E = [for (j = [0 : len(P) - 1]) let(a = P[j], b = P[(j + 1) % len(P)]) [a, b, min(a[0], b[0]) - t, max(a[0], b[0]) + t, min(a[1], b[1]) - t, max(a[1], b[1]) + t]], R8 = runs8(E), n = len(Q),
    C = len(M) == n ? [] : [for (h = [0 : 1 : len(M) - 1]) if (h > 0 ? M[h] == M[h - 1] : M[h] == M[len(M) - 1]) M[h]])
  len([for (i = [0 : 8 : n - 1]) let(z = min(i + 7, n - 1), q = [for (k = [i : z]) Q[k]], b = bbp(q), box = [0, 0, b[0][0], b[1][0], b[0][1], b[1][1]], S = [for (f = R8) if (overlap(box, f)) for (h = [f[0] : f[1]]) if (overlap(box, E[h])) E[h]])
      for (k = [i : z]) let(v = Q[k], d = min(concat([1e9], [for (g = S) if (v[0] >= g[2] && v[0] <= g[3] && v[1] >= g[4] && v[1] <= g[5]) segdist(v, g[0], g[1])]))) if (d < t - 1e-4 - t * 1e-3 - (len(C) > 0 ? 0.01 : 0) || (d > t + 0.02 && isin(k, C))) 1]) == 0);
// where each point of an outline goes when its sides move, for one step
function vdirs(P) = let(n = len(P), N = [for (i = [0 : n - 1]) let(d = u2(P[(i + 1) % n] - P[i])) [-d[1], d[0]]]) [for (i = [0 : n - 1]) let(a = N[(i + n - 1) % n], b = N[i], c = a * b) c < -0.9 ? undef : (a + b) / (1 + c)];
// the sides of an outline and the way they face. round 1: a corner that points out opens into an arc as it moves out, -1: one that points in, moving in
function facing(P, round = 0) = let(n = len(P), N = [for (i = [0 : n - 1]) let(d = u2(P[(i + 1) % n] - P[i])) [-d[1], d[0]]], K = [for (i = [0 : n - 1]) let(a = N[(i + n - 1) % n], b = N[i], w = atan2(cross(a, b), a * b)) round * w < 10 ? 0 : ceil(abs(w) / 3.75)])
  [[for (i = [0 : n - 1]) for (k = [0 : K[i]]) P[i]], [for (i = [0 : n - 1]) for (k = [0 : K[i]]) k == K[i] ? N[i] : let(w = atan2(cross(N[(i + n - 1) % n], N[i]), N[(i + n - 1) % n] * N[i])) rot2(N[(i + n - 1) % n], w * (k + 0.5) / K[i])]];
function ways(P, lo, hi) = let(F = facing(P), U = way(F[0], F[1], lo), V = way(F[0], F[1], hi)) is_undef(U) || is_undef(V) || !wayok(U, P, lo) || !wayok(V, P, hi) ? undef : [U, V];
// An outline as its convex hull and the pockets to take off it. When it gets smaller the hull gets smaller and the pockets larger, each by
// itself, so a thin place between two pockets may come apart. A pocket's open side is moved well clear of the hull.
function pockets(P) = let(n = len(P), H = qs(hull2d_path(P)), m = len(H), b = bbp(P), w = norm(b[1] - b[0])) concat([[for (h = H) P[h]]],
  [for (i = [0 : m - 1]) let(k = H[i], j = i == m - 1 ? H[0] + n : H[i + 1]) if (j > k + 1) let(d = u2(P[j % n] - P[k]), o = [d[1], -d[0]] * w) concat([for (v = [k : j]) P[v % n]], [P[j % n] + o, P[k] + o])]);
// [first band, last band, for every outline [is it an outside one, its rings as (height, points)]], or undef when the skin can't be used. Where the
// outline can't be moved all the way (an arm as thin as its two rounds), the bands that go furthest are left to roof() and the skin does the rest
function skin(r, grow, zs) = (len(r[6]) == 0 || rims == "steps" || HAIR > 1 || !isin(r[2][0], ["sk", "t", "pp", "c"])) ? undef
  : let(L0 = r[2][0] == "c" ? [for (c = r[2][1]) circ_pts(c, r[2][2] / 2)] : loops_of(r)) (is_undef(L0) || len([for (P = L0) each P]) > 1500) ? undef
  : let(L = [for (P = L0) unstep(P)], out = [for (P = L) area2(P) > 0], f = function(z) -grow * (inset(r[6], z) - inset(r[6], z, 1)),
      B = [for (i = [0 : len(zs) - 2]) [f(zs[i] + 1e-6), f(zs[i + 1] - 1e-6)]], deep = [for (b = B) max(abs(b[0]), abs(b[1]))], T = uniq(qs(deep)), n = len(T))
    // a solid inside the hole of another one is not for this
    (!isin(true, out) || (len([for (o = out) if (o) 1]) > 1 && len([for (i = [0 : len(L) - 1]) if (!out[i]) for (j = [0 : len(L) - 1]) if (out[j] && inpoly(L[i], L[j][0])) 1]) > 0)) ? undef
    : let(a = skinto(zs, L, out, B, deep, T[n - 1])) !is_undef(a) || n < 3 ? a : let(b = skinto(zs, L, out, B, deep, T[n - 2])) !is_undef(b) || n < 4 ? b : skinto(zs, L, out, B, deep, T[n - 3]);
function skinto(zs, L, out, B, deep, cap) = let(I = [for (i = [0 : len(B) - 1]) if (deep[i] < cap + 1e-5) i], i0 = I[0], i1 = I[len(I) - 1], e = [for (i = I) each B[i]], lo = min(e), hi = max(e),
      G = concat([[zs[i0] - (i0 > 0 ? 0.001 : 0), B[i0][0]]], [for (i = [i0 : i1]) each concat([[zs[i + 1], B[i][1]]], i < i1 && abs(B[i][1] - B[i + 1][0]) > 0.002 ? [[zs[i + 1], B[i + 1][0]]] : [])]))
    i1 - i0 != len(I) - 1 ? undef
    // what runs into another outline is right all the same: two solids are joined, and holes are taken off one after another
    : let(wy = function(P) ways(P, min(0, lo), max(0, hi)),
        A = [for (i = [0 : len(L) - 1]) let(w = wy(L[i])) each !is_undef(w) || !out[i] || lo < -1e-4 || len([for (o = out) if (o) 1]) > 1 ? [[out[i], w]] : let(H = pockets(L[i])) [for (k = [0 : len(H) - 1]) [k == 0, wy(H[k])]]])
    len([for (q = A) if (is_undef(q[1])) 1]) > 0 ? undef
    : [i0, i1, [for (q = A) let(U = q[1][0], V = q[1][1], pt = function(z, e) let(W = e < 0 ? U : V, Q = wayat(W, e)) [z, [for (m = waymap(W, e)) Q[m]]]) [q[0], [for (k = [0 : len(G) - 1]) let(a = G[k], b = G[k + 1])
        each concat([pt(a[0], a[1])], k == len(G) - 1 ? [] : let(W = a[1] + b[1] < 0 ? U : V, x = abs(a[1]), y = abs(b[1]), T = [for (s = W) if (s[0] > min(x, y) + 1e-3 && s[0] < max(x, y) - 1e-3) s[0]], n = len(T))
          [for (h = [0 : 1 : n - 1]) let(t = T[x < y ? h : n - 1 - h]) pt(a[0] + (b[0] - a[0]) * (t - x) / (y - x), a[1] + b[1] < 0 ? -t : t)])]]]];
// points that lie on each other count as the first of them
function firsts(P) = let(n = len(P), F = [for (i = 0, k = 0; i < n; i = i + 1, k = i < n && norm(P[i] - P[i - 1]) > 1e-5 ? i : k) k]) norm(P[0] - P[n - 1]) > 1e-5 ? F : [for (k = F) k == F[n - 1] ? 0 : k];
module stack(G) { n = len(G[0][1]); m = len(G); F = [for (g = G) firsts(g[1])]; polyhedron([for (g = G) for (q = g[1]) [q[0], q[1], g[0]]],
  concat([[for (i = [0 : n - 1]) if (F[0][i] == i) i]], [[for (i = [n - 1 : -1 : 0]) if (F[m - 1][i] == i) (m - 1) * n + i]],
    [for (k = [0 : m - 2]) let(A = F[k], B = F[k + 1], a = k * n, b = a + n) for (i = [0 : n - 1]) let(j = (i + 1) % n) each concat(B[i] == B[j] ? [] : [[a + A[i], b + B[i], b + B[j]]], A[i] == A[j] ? [] : [[a + A[i], b + B[j], a + A[j]]])]), convexity = 10); }
module skinned(K) { difference() { for (k = K) if (k[0]) stack(k[1]);
    for (k = K) if (!k[0]) let(G = k[1], m = len(G)) stack([for (g = concat([[G[0][0] - 1, G[0][1]]], G, [[G[m - 1][0] + 1, G[m - 1][1]]])) [g[0], [for (i = [len(g[1]) - 1 : -1 : 0]) g[1][i]]]]); } }
module slab(r, grow) {
  zs = zlist(r[4], r[5], r[6]); K = skinof(r, grow, zs);
  if (!is_undef(K)) multmatrix(mat(r[3])) skinned(K[2]);
  multmatrix(mat(r[3])) for (i = [0 : len(zs) - 2]) if (is_undef(K) || i < K[0] || i > K[1]) {
    z0 = zs[i]; z1 = zs[i + 1]; h = z1 - z0;
    ov = i > 0 ? 0.001 : 0;   // bands overlap a little, or a film is left between them
    if (rims == "steps") { z = (z0 + z1) / 2; translate([0, 0, z0 - ov]) linear_extrude(h + ov) flat2(r, grow * (inset(r[6], z) - inset(r[6], z, 1))); }
    else {
      e0 = grow * (inset(r[6], z0 + 1e-6) - inset(r[6], z0 + 1e-6, 1)); e1 = grow * (inset(r[6], z1 - 1e-6) - inset(r[6], z1 - 1e-6, 1)); inside = max(e0, e1) < 1e-4 || r[1] == "flare";
      if (abs(e1 - e0) < 1e-4) translate([0, 0, z0 - ov]) linear_extrude(h + ov) flat2(r, e0);
      else if ((e0 > e1) == inside) translate([0, 0, z0 - ov]) ramp_up(r, inside, max(e0, e1), min(e0, e1), h + ov);
      else translate([0, 0, z1 + ov]) mirror([0, 0, 1]) ramp_up(r, inside, max(e0, e1), min(e0, e1), h + ov);
    }
  }
}
// a slab, and the stretches of its rounded rims that stay sharp put back
module stay(r, grow) { multmatrix(mat(r[3])) for (e = r[12]) { d = u2(e[1] - e[0]); t = e[4] + 0.01; in = [-d[1], d[0]] * t * -grow; o = 0.01 * grow * [-d[1], d[0]];
  w = 0.003 * d;   // pieces overlap by a hair, or a film is left between them
  translate([0, 0, e[3] > 0 ? e[2] - t : e[2] - 1]) linear_extrude(t + 1) { polygon([e[0] + o - w, e[1] + o + w, e[1] + in + w, e[0] + in - w]);
    // fill the fan between this piece and the one that goes on from it
    for (f = r[12]) if (f != e && norm(f[0] - e[1]) < 1e-4) { g = u2(f[1] - f[0]); if (d * g > -0.9) { im = [-g[1], g[0]] * t * -grow; polygon([e[1], e[1] + in, e[1] + (in + im) / (1 + d * g), e[1] + im]); } } } } }
module slabs(r, grow) {
  if (len(r[12]) == 0) slab(r, grow);
  else if (grow < 0) { slab(r, grow); intersection() { slab(upd(r, 6, []), grow); stay(r, grow); } }
  else { slab(upd(r, 6, []), grow); difference() { slab(r, grow); stay(r, grow); } }
}
// A part turn starts in the sketch's plane and goes toward the side the sketch faces (checked against the kernel on xy, xz and yz, both axes).
module revolved(r, e = 0) {
  fr = r[3]; ax = r[9][0]; at = r[9][1]; u = fr[1]; v = fr[2]; n = fr[3]; o = fr[0];
  g = (is_num(r[9][2]) && abs(r[9][2]) < 360) ? r[9][2] : 360;
  sides = (abs(r[5]) > 200 && abs(r[5]) < BIG / 2) ? 2 * circle_sides : circle_sides;
  b = r[2][0] == "sk" ? skbb(r[2][1]) : undef; k = ax == "x" ? 1 : 0; both = g != 360 && !is_undef(b) && b[0][k] < at - 1e-4 && b[1][k] > at + 1e-4;
  if (ax == "x") multmatrix(mat([o + v * at, v, n, u])) turn(g, sides, both) mirror([1, -1]) translate([0, -at]) offset(delta = e) prof(r);
  else multmatrix(mat([o + u * at, u, -n, v])) turn(g == 360 ? 360 : -g, sides, both) translate([-at, 0]) offset(delta = e) prof(r);
}
// rotate_extrude only takes the right side of the axis, so what is drawn on the left is turned as its mirror image: a part turn goes toward the side the sketch faces there too.
// With shapes on both sides the sketch turns as one, like a hinge: the left goes toward that side and the right goes the other way
module turn(g, sides, both) for (s = [1, -1]) scale([s, 1, 1]) rotate_extrude(angle = both && s == 1 ? -g : g, $fn = sides) intersection() { translate([0, -BIG]) square([BIG, 2 * BIG]); scale([s, 1]) children(); }
module cones(r) { p = r[2]; h = -r[4]; multmatrix(mat(r[3])) for (q = p[1]) translate([q[0], q[1], -h]) cylinder(d1 = p[3], d2 = p[2] + 2 * EPS * (p[2] - p[3]) / 2 / h, h = h + EPS, $fn = seg(p[2] / 2)); }
// one straight edge: the sliver a round (1) or a bevel (2) takes off. x and y of its frame point out of the two faces, z runs along the edge
module wedge(w) { s = w[2]; multmatrix(mat(w[0])) translate([0, 0, w[3]]) linear_extrude(w[4] - w[3])
  polygon(concat([[1, -s], [1, 1], [-s, 1]], w[1] == 2 ? [[-s, 0], [0, -s]] : [for (i = [0 : 12]) [-s, -s] + s * [cos(90 - 7.5 * i), sin(90 - 7.5 * i)]])); }
module vnfs(r) { if (len(r[9]) == 0) vnfs0(r); else intersection() { vnfs0(r); multmatrix(mat(r[3])) multmatrix(mat(r[9][0])) cylinder(r = r[9][2], h = r[9][1]); } }
module vnfs0(r) { multmatrix(mat(r[3])) difference() { polyhedron(r[2][1][0][0], r[2][1][0][1], convexity = 10); if (len(r[2][1]) > 1) polyhedron(r[2][1][1][0], r[2][1][1][1], convexity = 10); } }
// An end whose outline is partly buried in another solid has no edge there, so nothing is rounded there: round the outline joined with
// that solid's own slice, then keep what lies in the outline.
// Only the part as it was when the edge was rounded counts: what a cut had taken from the other solid by then is not in the way, and neither is
// a solid that was added later.
function stepof(nm) = let(n = (len(nm) > 3 && nm[len(nm) - 3] == "#") ? part_of(nm, 0, len(nm) - 3) : nm, k = [for (i = [0 : 1 : len(S) - 1]) if (S[i][0] == "feat" && S[i][1] == n) i]) len(k) > 0 ? k[0] : 0;
BORN = [for (r = R) stepof(r[0])];
function rimstep(i, m) = let(k = [for (h = R[i][13]) if (!isin(m, h[2])) stepof(h[0])]) len(k) > 0 ? max(k) : BORN[i];
function cutsof(j, i, T) = [for (c = [j + 1 : 1 : len(R) - 1]) if (BORN[c] < T && rkind(R[c]) == 2 && boxmeet(truebox(R[c]), R[i][10]) && boxmeet(truebox(R[c]), R[j][10])) c];
function buried(i) = let(r = R[i], L = (r[1] == "add" && len([for (m = r[6]) if (m[2] < 3) 1]) > 0) ? loops_of(r) : undef) is_undef(L) ? []
  : [for (m = r[6]) if (m[2] < 3) let(z = m[0] - m[1] * 0.02, T = rimstep(i, m), S = [for (j = [0 : 1 : len(R) - 1]) if (j != i && BORN[j] < T && (R[j][1] == "add" || R[j][1] == "rev") && boxmeet(R[j][10], r[10])) [j, cutsof(j, i, T)]],
        B = len(S) == 0 ? [] : [for (P = L) for (k = [0 : len(P) - 1]) let(d = P[(k + 1) % len(P)] - P[k], ln = norm(d)) if (ln > 1e-3) let(q = (P[k] + P[(k + 1) % len(P)]) / 2 + [-d[1], d[0]] / ln * -0.05, w = fromsk(r[3], q, z))
          len([for (j = S) if (inrec(R[j[0]], w) && len([for (c = j[1]) if (R[c][1] == "cut" && incut(R[c], w)) 1]) == 0) 1]) > 0 ? 1 : 0])
      if (len(B) > 0 && max(B) == 1) z];
BUR = [for (i = [0 : 1 : len(R) - 1]) buried(i)];
module slice_of_others(i, z) { f = R[i][3]; m = mat(f); o = f[0]; T = max([for (m = R[i][6]) if (m[2] < 3 && m[0] - m[1] * 0.02 == z) rimstep(i, m)]);
  projection(cut = true) translate([0, 0, -z]) multmatrix([[f[1][0], f[1][1], f[1][2], -o * f[1]], [f[2][0], f[2][1], f[2][2], -o * f[2]], [f[3][0], f[3][1], f[3][2], -o * f[3]], [0, 0, 0, 1]])
    for (j = [0 : 1 : len(R) - 1]) if (j != i && BORN[j] < T && (R[j][1] == "add" || R[j][1] == "rev") && boxmeet(R[j][10], R[i][10])) { C = cutsof(j, i, T); if (len(C) == 0) body(R[j]); else difference() { body(R[j]); for (c = C) tool(RD[c]); } } }
module bodyi(i) { if (len(BUR[i]) == 0) body(RD[i]);
  else { at = function(m) m[2] < 3 ? m[0] - m[1] * 0.02 : undef;   // each end on its own: the other one may be free
    intersection() { body(upd(RD[i], 6, [for (m = RD[i][6]) if (!isin(at(m), BUR[i])) m]));
      intersection_for (z = uniq(qs(BUR[i]))) body(upd(upd(RD[i], 6, [for (m = RD[i][6]) if (at(m) == z) m]), 2, ["un", R[i][2], i, z])); } } }
module body(r) {
  if (r[1] == "addv") vnfs(r); else
  if (r[1] == "add") { if (len(r[11]) > 0) difference() { slabs(r, -1); for (w = r[11]) wedge(w); } else slabs(r, -1); }
  else if (r[1] == "flare") difference() { intersection() { slab(r, 1); multmatrix(mat(r[9][1])) translate([0, 0, -BIG]) linear_extrude(2 * BIG) prof([0, "", r[9][0]]); }
    multmatrix(mat(r[3])) translate([0, 0, r[4] - 1]) linear_extrude(r[5] - r[4] + 2) offset(delta = -0.01) prof(r); }
  else if (r[1] == "rev") revolved(r, len([for (s = R) if (rkind(s) == 1 && s[0] != r[0]) 1]) > 0 ? 0.001 * HAIR : 0);   // a hair larger, so that no film is left where it only touches another solid
}
module tool(r) {
  if (r[1] == "cutv") vnfs(r); else
  if (r[2][0] == "k") cones(r);
  else if (r[2][0] == "kk") multmatrix(mat(r[3])) for (q = r[2][1]) translate([q[0], q[1], r[4]]) cylinder(d1 = r[2][3], d2 = r[2][2], h = r[5] - r[4], $fn = seg(r[2][2] / 2));
  else if (r[1] == "cut" || r[1] == "keep") { if (len(r[11]) > 0) difference() { slabs(r, 1); for (w = r[11]) wedge(w); } else slabs(r, 1); }
  else if (r[1] == "revcut" || r[1] == "revkeep") revolved(r);
  else if (r[1] == "half") multmatrix(mat(r[3])) translate([-BIG, -BIG, r[4]]) cube([2 * BIG, 2 * BIG, r[5] - r[4]]);
}
// Steps of one kind in a row are done together, and a long list is split in two halves, so that the depth stays small:
// the first half is built, the second half's cuts are taken from it, and the second half's own solid is added.
function rkind(r) = isin(r[1], ["add", "addv", "rev", "flare"]) ? 1 : isin(r[1], ["keep", "revkeep"]) ? 3 : 2;
RUNS = [for (i = [0 : 1 : len(R) - 1]) if (i == 0 || rkind(R[i]) != rkind(R[i - 1]) || rkind(R[i]) == 3) let(e = [for (j = [i + 1 : 1 : len(R)]) if (j == len(R) || rkind(R[j]) != rkind(R[i]) || rkind(R[i]) == 3) j][0]) [rkind(R[i]), i, e - 1]];
// the hair by which solids overlap: 1 for anything up to half a metre, more for giants, whose coordinates are coarser in the file
HAIR = max(concat([1], [for (r = R) if (!is_undef(r[10])) for (p = r[10]) for (v = p) if (is_num(v) && abs(v) < BIG / 2) abs(v) / 500]));
function touches(r, z, way, i) = let(p = r[3][0] + r[3][3] * z, n = r[3][3] * way) len([for (m = r[6]) if (abs(m[0] - z) < 1e-5 && m[2] != 3) 1]) == 0
  && len([for (s = R) if (s[1] == "add" && s[0] != r[0] && abs(s[3][3] * n) > 0.99999) let(k = s[3][3] * n > 0 ? s[4] : s[5]) if (abs((s[3][0] + s[3][3] * k - p) * n) < 1e-4 * HAIR) 1])
     + len([for (j = [0 : 1 : i - 1]) let(s = R[j]) if (s[1] == "cut" && abs(s[3][3] * n) > 0.99999) let(k = s[3][3] * n > 0 ? s[5] : s[4]) if (abs(k) < BIG / 2 && abs((s[3][0] + s[3][3] * k - p) * n) < 1e-4 * HAIR) 1]) > 0;   // the floor of an earlier pocket counts too
// and a cut that ends flush with the outside of a solid goes a hair further, or a film is left there
function flush(r, z, way, i) = let(n = r[3][3] * way, p = r[3][0] + r[3][3] * z) abs(z) < BIG / 2
  && len([for (m = r[6]) if (abs(m[0] - z) < 1e-5) 1]) == 0 && len([for (j = [0 : 1 : i - 1]) let(s = R[j]) if (rkind(s) == 1) let(e = max([for (v = n) abs(v)]) > 0.99999, f = (e && !is_undef(s[10])) ? far(s[10], n) : undef, g = s[3][3] * n) if ((!is_undef(f) && abs(f - p * n) < 1e-4 * HAIR) || (!e && s[1] == "add" && abs(g) > 0.99999 && abs((s[3][0] + s[3][3] * (g > 0 ? s[5] : s[4]) - p) * n) < 1e-4 * HAIR)) 1]) > 0;
RD = [for (i0 = [0 : 1 : len(R) - 1]) let(r = R[i0]) r[1] == "cut" ? (let(a = flush(r, r[4], -1, i0), b = flush(r, r[5], 1, i0)) (!a && !b) ? r : [for (i = [0 : len(r) - 1]) i == 4 && a ? r[4] - 0.01 * HAIR : i == 5 && b ? r[5] + 0.01 * HAIR : r[i]]) : r[1] != "add" ? r : let(a = touches(r, r[4], -1, i0), b = touches(r, r[5], 1, i0)) (!a && !b) ? r : [for (i = [0 : len(r) - 1]) i == 4 && a ? r[4] - 0.002 * HAIR : i == 5 && b ? r[5] + 0.002 * HAIR : r[i]]];
// every skin once: a solid that others are buried in is drawn again for each of its slices. The rest of a record says which skin it is
MET = [for (i = [0 : 1 : len(R) - 1]) len([for (k = [0 : 1 : len(R) - 1]) if (k != i && len(BUR[k]) > 0 && boxmeet(R[i][10], R[k][10])) 1]) > 0];
SKINS = len(ERR) > 0 ? [] : [for (i = [0 : 1 : len(R) - 1]) let(a = R[i], b = RD[i], g = a[1] == "add" ? -1 : 1) if (len(a[6]) > 0)
  each concat(len(BUR[i]) == 0 ? [skinkey(b, g)] : [], a[1] == "add" && MET[i] && (a != b || len(BUR[i]) > 0) ? [skinkey(a, g)] : [])];
function skinkey(r, g) = [r[0], g, [r[2], r[3], r[4], r[5], r[6]], skin(r, g, zlist(r[4], r[5], r[6]))];
function skinof(r, g, zs) = len(r[6]) == 0 ? undef : let(h = [for (q = SKINS) if (q[0] == r[0] && q[1] == g && q[2] == [r[2], r[3], r[4], r[5], r[6]]) q]) len(h) > 0 ? h[0][3] : skin(r, g, zs);
module run_of(q) { for (i = [q[1] : q[2]]) if (q[0] == 1) bodyi(i); else tool(RD[i]); }
module solid(a, b) {   // the solid that runs a..b make by themselves
  if (b - a < 12) steps(a, b);
  else { m = floor((a + b) / 2);
    intersection() { difference() { solid(a, m); for (i = [m + 1 : b]) if (RUNS[i][0] == 2) run_of(RUNS[i]); }
      if (len([for (i = [m + 1 : b]) if (RUNS[i][0] == 3) 1]) > 0) intersection_for(i = [for (i = [m + 1 : b]) if (RUNS[i][0] == 3) i]) run_of(RUNS[i]); else translate([-BIG, -BIG, -BIG]) cube(2 * BIG); }
    solid(m + 1, b); }
}
module steps(a, b) {
  if (b >= a) { q = RUNS[b];
    if (q[0] == 1) { steps(a, b - 1); run_of(q); }
    else if (q[0] == 3) intersection() { steps(a, b - 1); run_of(q); }
    else difference() { steps(a, b - 1); run_of(q); } }
}
module part() { color(is_undef(COLOR) ? "#d97757" : COLOR) solid(0, len(RUNS) - 1); }
module note_lines(lines, size) { for (i = [0 : len(lines) - 1]) translate([0, -i * size * 1.6, 0]) linear_extrude(0.6) text(lines[i], size = size); }
function part_of(s, a, b) = b <= a ? "" : chr([for (i = [a : b - 1]) ord(s[i])]);
function lastsp(s, n, i) = i <= 0 ? n : s[i] == " " ? i : lastsp(s, n, i - 1);
function wrap1(s, n) = len(s) <= n ? [s] : let(k = lastsp(s, n, n)) concat([part_of(s, 0, k)], wrap1(part_of(s, s[k] == " " ? k + 1 : k, len(s)), n));
module error_plate() {
  lines = concat(["PARTDOWN READER CAN'T DRAW THIS PART", "", "Send a screenshot of this plate to your AI:", ""], ASK_ERR, ["", str("Partdown Reader ", READER_VERSION)]);
  color("#f4f2ec") translate([-80, -len(lines) * 8 - 4, 0]) cube([160, len(lines) * 8 + 12, 1.2]);
  color("#c0392b") translate([-76, -6, 1.2]) note_lines(lines, 4.6);
}
module warn_notes() { lines = concat(["CHECK:"], [for (w = WARN) each wrap1(w, 60)], FIXABLE ? ["", "To fix it, send a screenshot of this to your AI:"] : [], FIXABLE ? ASK_WARN : [], ["", str("Partdown Reader ", READER_VERSION)]); color("#c0392b") translate([-60, -70, 0]) note_lines(lines, 4); }
module mw_plate_1() { if (len(ERR) > 0) error_plate(); else part(); }
module mw_assembly_view() { if (len(ERR) > 0) error_plate(); else { part(); if (len(WARN) > 0) warn_notes(); } }
if (show == "part") mw_plate_1();
else if (show == "view") mw_assembly_view();
