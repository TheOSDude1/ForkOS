// Calcolatrice ForkOS (GPL-3.0-or-later): motore di calcolo.
// L'espressione interna usa caratteri semplici:
//   cifre . + - * / ( ) % ^ ² π   e le funzioni s( c( t( r(  (sin cos tan √)
// Niente eval: un piccolo analizzatore ricorsivo. Angoli in gradi.
.pragma library

var FUNCS = { s: "sin", c: "cos", t: "tan", r: "√" };

function isOp(ch) { return "+-*/^".indexOf(ch) >= 0; }
function isDigit(ch) { return ch >= "0" && ch <= "9"; }

// ---------- calcolo ----------
function evaluate(expr) {
    var i = 0;
    function peek() { return expr.charAt(i); }
    function fail() { throw new Error("sintassi"); }

    function parseExpr() {
        var v = parseTerm();
        while (peek() === "+" || peek() === "-") {
            var op = expr.charAt(i++);
            var r = parseTerm();
            v = op === "+" ? v + r : v - r;
        }
        return v;
    }
    function startsPrimary(ch) { return isDigit(ch) || ch === "." || ch === "π" || ch === "(" || FUNCS[ch] !== undefined; }
    function parseTerm() {
        var v = parseUnary();
        for (;;) {
            var ch = peek();
            if (ch === "*" || ch === "/") {
                i++;
                var r = parseUnary();
                if (ch === "*") v = v * r;
                else { if (r === 0) throw new Error("divisione per zero"); v = v / r; }
            } else if (startsPrimary(ch)) {
                v = v * parseUnary();            // moltiplicazione implicita: 2π, 3(4)
            } else break;
        }
        return v;
    }
    function parseUnary() {
        if (peek() === "-") { i++; return -parseUnary(); }
        if (peek() === "+") { i++; return parseUnary(); }
        return parsePower();
    }
    function parsePower() {
        var b = parsePostfix();
        if (peek() === "^") { i++; return Math.pow(b, parseUnary()); }
        return b;
    }
    function parsePostfix() {
        var v = parsePrimary();
        for (;;) {
            if (peek() === "²") { i++; v = v * v; }
            else if (peek() === "%") { i++; v = v / 100; }
            else break;
        }
        return v;
    }
    function closeParen() { if (peek() === ")") i++; else if (i < expr.length) fail(); }
    function parsePrimary() {
        var ch = peek();
        if (ch === "(") { i++; var v = parseExpr(); closeParen(); return v; }
        if (ch === "π") { i++; return Math.PI; }
        if (FUNCS[ch] !== undefined) {
            i++;
            if (peek() !== "(") fail();
            i++;
            var a = parseExpr(); closeParen();
            var rad = a * Math.PI / 180;
            if (ch === "s") return round(Math.sin(rad));
            if (ch === "c") return round(Math.cos(rad));
            if (ch === "t") {
                if (Math.abs(((a % 180) + 180) % 180 - 90) < 1e-12) throw new Error("tangente infinita");
                return round(Math.tan(rad));
            }
            if (a < 0) throw new Error("radice di un negativo");
            return Math.sqrt(a);
        }
        var start = i;
        while (isDigit(peek()) || peek() === ".") i++;
        if (start === i) fail();
        var s = expr.substring(start, i);
        if (s.split(".").length > 2) fail();
        return parseFloat(s === "." ? "0" : s);
    }

    if (expr === "") return 0;
    var v = parseExpr();
    if (i !== expr.length) fail();
    if (!isFinite(v)) throw new Error("risultato troppo grande");
    return v;
}

function round(x) { return Math.abs(x) < 1e-12 ? 0 : parseFloat(x.toPrecision(12)); }

// ---------- formattazione all'italiana ----------
function groupInt(s) {
    var neg = s.charAt(0) === "-";
    if (neg) s = s.substring(1);
    var out = "";
    while (s.length > 3) { out = "." + s.substring(s.length - 3) + out; s = s.substring(0, s.length - 3); }
    return (neg ? "-" : "") + s + out;
}

function formatNumber(v) {
    if (!isFinite(v)) return "Errore";
    v = round(v);
    if (v === 0) return "0";
    var a = Math.abs(v);
    if (a >= 1e15 || a < 1e-9) {
        var e = v.toExponential(8).replace(/\.?0+e/, "e");
        return e.replace(".", ",").replace("e+", " × 10^").replace("e-", " × 10^-");
    }
    var s = v.toFixed(10).replace(/0+$/, "").replace(/\.$/, "");
    var parts = s.split(".");
    return groupInt(parts[0]) + (parts.length > 1 ? "," + parts[1] : "");
}

// numero come appare mentre si scrive (mantiene la virgola finale e gli zeri)
function formatTyped(run) {
    var parts = run.split(".");
    var head = parts[0] === "" ? "0" : groupInt(parts[0]);
    return head + (parts.length > 1 ? "," + parts[1] : "");
}

function display(expr) {
    var out = "", run = "";
    function flush() { if (run !== "") { out += formatTyped(run); run = ""; } }
    for (var k = 0; k < expr.length; k++) {
        var ch = expr.charAt(k);
        if (isDigit(ch) || ch === ".") { run += ch; continue; }
        flush();
        if (ch === "*") out += " × ";
        else if (ch === "/") out += " ÷ ";
        else if (ch === "+") out += " + ";
        else if (ch === "-") {
            var prev = k === 0 ? "" : expr.charAt(k - 1);
            out += (prev === "" || isOp(prev) || prev === "(") ? "−" : " − ";
        }
        else if (ch === "^") out += "^";
        else if (FUNCS[ch] !== undefined) out += FUNCS[ch];
        else out += ch;
    }
    flush();
    return out === "" ? "0" : out;
}

// numero interno ("15000", "-0.5") dal risultato, per continuare i calcoli
function toExpr(v) {
    v = round(v);
    var s = String(v);
    if (s.indexOf("e") >= 0) s = v.toFixed(20).replace(/0+$/, "").replace(/\.$/, "");
    return s;
}

// ---------- modifiche all'espressione ----------
function lastChar(expr) { return expr.charAt(expr.length - 1); }

function input(expr, key) {
    var last = lastChar(expr);
    if (isDigit(key)) {
        // un solo zero iniziale in un numero
        var m = expr.match(/(^|[^0-9.])0$/);
        if (m && key !== "0") return expr.substring(0, expr.length - 1) + key;
        if (m && key === "0") return expr;
        return expr + key;
    }
    if (key === ".") {
        var run = expr.match(/[0-9.]*$/)[0];
        if (run.indexOf(".") >= 0) return expr;
        return expr + (run === "" ? "0." : ".");
    }
    if (isOp(key)) {
        if (expr === "") return key === "-" ? "-" : "0" + key;
        if (isOp(last)) {
            if (key === "-" && last !== "-") return expr + "-";     // es. 5×−2
            var base = expr.replace(/[+\-*/^]+$/, "");
            return base === "" ? (key === "-" ? "-" : "0" + key) : base + key;
        }
        if (last === "(" ) return key === "-" ? expr + "-" : expr;
        return expr + key;
    }
    if (key === "(" ) return expr + "(";
    if (key === ")") {
        var open = (expr.match(/\(/g) || []).length, close = (expr.match(/\)/g) || []).length;
        if (open > close && !isOp(last) && last !== "(") return expr + ")";
        return expr;
    }
    if (FUNCS[key] !== undefined) return expr + key + "(";
    if (key === "π") return expr + "π";
    if (key === "²" || key === "%") {
        if (expr === "" || isOp(last) || last === "(") return expr;
        return expr + key;
    }
    return expr;
}

function backspace(expr) {
    if (expr === "") return "";
    var cut = expr.substring(0, expr.length - 1);
    if (lastChar(expr) === "(" && FUNCS[lastChar(cut)] !== undefined) cut = cut.substring(0, cut.length - 1);
    return cut;
}

// ± sul numero in fondo
function negate(expr) {
    var m = expr.match(/[0-9.π]+[²%]*$/);
    if (!m) return expr === "" ? "-" : expr;
    var i = expr.length - m[0].length;
    var before = expr.charAt(i - 1);
    var beforeBefore = i >= 2 ? expr.charAt(i - 2) : "";
    var unary = i - 1 === 0 || isOp(beforeBefore) || beforeBefore === "(";
    if (before === "-" && unary) return expr.substring(0, i - 1) + expr.substring(i);
    if (before === "-") return expr.substring(0, i - 1) + "+" + expr.substring(i);
    if (before === "+") return expr.substring(0, i - 1) + "-" + expr.substring(i);
    return expr.substring(0, i) + "-" + expr.substring(i);
}
