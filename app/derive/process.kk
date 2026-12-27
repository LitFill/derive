module app/derive/process

import std/os/file
import std/os/path

import util

import app/derive/ast
import app/derive/syntax
import app/log
import app/derive/show
import app/derive/eq
import app/derive/cmp
import app/derive/add

//========================================
// Definition processing pipeline
//========================================

pub type definition
  Type-def(data : type-data, block : string)
  Struct-def(data : struct-data, block : string)
  DerivedTypeDef(code : string)
  DerivedStructDef(code : string)
  Derive-line(line : int, name : string, derivables : list<derivable>, raw-line : string)
  Other(content : string)

fun derivable-of-name(s : string) : maybe<derivable>
  all-derivables.find(fn(d) d.derivable/name == s.trim.to-lower)

// Strip declaration modifiers so the scanner recognizes `pub`, `abstract`,
// and `value` in any of the usual orders. Whitespace between modifiers is
// flexible: `pub  type` (two spaces) must still be recognized.
fun drop-word(s : string, w : string) : string
  val t = s.trim
  if t.starts-with(w).is-just then
    val rest = t.slice.drop(w.list.length).string
    match rest.list
      Cons(c, _) -> if c == ' ' || c == '\t' then rest.trim else t
      Nil -> t
  else t

fun strip-attrs(s : string) : <div> string
  // Loop to a fixpoint so modifiers in any order are stripped.
  val t = s.trim.drop-word("pub").drop-word("abstract").drop-word("value")
  if t == s.trim then t else t.strip-attrs()

// Delimiter delta for a line, ignoring string and character literals.
// mode: 0 = normal, 1 = inside a string, 2 = inside a character literal.
fun delim-scan(cs : list<char>, depth : int, mode : int) : int
  match cs
    Nil -> depth
    Cons(c, rest) ->
      if mode == 1 then
        if c == '\\' then
          match rest
            Nil -> depth
            Cons(_, rest2) -> delim-scan(rest2, depth, 1)
        elif c == '"' then
          delim-scan(rest, depth, 0)
        else
          delim-scan(rest, depth, 1)
      elif mode == 2 then
        if c == '\\' then
          match rest
            Nil -> depth
            Cons(_, rest2) -> delim-scan(rest2, depth, 2)
        elif c == '\'' then
          delim-scan(rest, depth, 0)
        else
          delim-scan(rest, depth, 2)
      elif c == '/' then
        match rest
          Cons('/', _) -> depth
          _ -> delim-scan(rest, depth, 0)
      elif c == '"' then
        delim-scan(rest, depth, 1)
      elif c == '\'' then
        delim-scan(rest, depth, 2)
      elif c == '(' || c == '[' || c == '{' then
        delim-scan(rest, depth + 1, 0)
      elif c == ')' || c == ']' || c == '}' then
        delim-scan(rest, depth - 1, 0)
      else
        delim-scan(rest, depth, 0)

fun delim-delta(s : string) : int
  delim-scan(s.list, 0, 0)
// Strip one trailing carriage return (CRLF line endings), per line, so
// CR bytes inside string literals are left alone.
fun drop-cr(line : string) : string
  match line.list.reverse
    Cons(c, rest) -> if c == '\r' then rest.reverse.string else line
    Nil -> line

// Comment body of a directive line: leading whitespace and the space after
// `//` are both optional, so `//t.derive(show)` and indented directives
// count. Nothing for non-comment lines.
fun directive-body(line : string)
  val t = line.trim
  if t.starts-with("//").is-just then Just(t.slice.drop(2).string.trim) else Nothing

fun is-directive-line(line : string) : bool
  match line.directive-body
    Just(body) -> body.find(".derive(").is-just
    Nothing -> False
// Any leading space or tab counts as indented block continuation; requiring
// exactly two spaces silently truncated blocks (tab-indented constructors).
fun is-indented-line(line : string) : bool
  match line.list
    Cons(c, _) -> c == ' ' || c == '\t'
    Nil -> False

pub fun extract-derive-info(line : string) : (string, list<derivable>)
  match line.split(".derive(")
    Cons(part, Cons(rest, _)) ->
      val content = match rest.split(")")
        Cons(head, _) -> head
        Nil -> ""
      val ds = content.split(",").map-maybe(derivable-of-name)
      (part.directive-body.default(part).trim, ds)
    _ -> ("", [])

// Raw content between `.derive(` and `)`, e.g. "show, eq"
fun derive-raw(line : string) : string
  match line.split(".derive(")
    Cons(_, Cons(rest, _)) ->
      match rest.split(")")
        Cons(head, _) -> head
        Nil -> ""
    _ -> ""

pub fun has-derive(line : string) : maybe<list<derivable>>
  match line.directive-body
    Just(body) ->
      if body.find(".derive(").is-just then
        val (_, ds) = extract-derive-info(line)
        Just(ds)
      else Nothing
    Nothing -> Nothing

pub fun scan-file(fname : string) : <exn, fsys, div> list<definition>
  val content = read-text-file(fname.path)
  val lines = content.lines.map(drop-cr)
  scan-lines(lines, 0, [])

fun scan-lines(lines : list<string>, i : int, acc : list<definition>) : <exn, fsys, div> list<definition>
  if i >= lines.length then
    return acc.reverse
  val line = lines[i].default("")
  val bare = strip-attrs(line)
  val is-type = bare.starts-with("type ").is-just
  val is-struct = bare.starts-with("struct ").is-just
  val m-derive = line.has-derive
  if is-type || is-struct then
    val (block-lines-rev, j) = collect-block(lines, i + 1, [line], delim-delta(line))
    val block-text = block-lines-rev.reverse.join("\n")
    val new-acc =
      if is-type then
        match ptype.run(block-text)
          Right(td : type-data) -> Cons(Type-def(td, block-text), acc)
          Left(_) -> block-lines-rev.foldr(acc) fn(l, ds) Cons(Other(l), ds)
      else
        match pstruct.run(block-text)
          Right(sd : struct-data) -> Cons(Struct-def(sd, block-text), acc)
          Left(_) -> block-lines-rev.foldr(acc) fn(l, ds) Cons(Other(l), ds)
    scan-lines(lines, j, new-acc)
  else
    match m-derive
      Just(ds) ->
        val (name, _) = extract-derive-info(line)
        scan-lines(lines, i + 1, Cons(Derive-line(i, name, ds, line), acc))
      Nothing -> scan-lines(lines, i + 1, Cons(Other(line), acc))

fun collect-block(lines : list<string>, start : int, rev-lines : list<string>, depth : int) : <div> (list<string>, int)
  match lines[start]
    Just(l)
      | l.is-empty ->
        collect-block(lines, start + 1, rev-lines, depth)
      | depth == 0 && l.is-directive-line ->
        (Cons("", rev-lines), start)
      | l.is-indented-line ->
        collect-block(lines, start + 1, Cons(l, rev-lines), depth + delim-delta(l))
      | depth > 0 ->
        collect-block(lines, start + 1, Cons(l, rev-lines), depth + delim-delta(l))
    _ -> (Cons("", rev-lines), start)

// True if the raw kind name must stay in the leftover directive comment:
// unknown kinds always stay; derived kinds are removed.
fun kind-kept(s : string, requested : list<derivable>) : bool
  match derivable-of-name(s)
    Nothing -> True
    Just(d) -> requested.any(fn(c) c.derivable/name == d.derivable/name).not

// What the most recent type/struct definition was. A derive directive applies
// to the nearest preceding definition, even across blank/comment lines.
type def-context
  No-context
  Type-context(td : type-data)
  Struct-context(sd : struct-data)

fun derive-one(st : def-context, k : derivable, ix : int, nm : string) : list<definition>
  match st
    Type-context(td) | td.name == nm ->
      match k
        Show    -> [DerivedTypeDef(td.show/derive)]
        ast/Eq  -> [DerivedTypeDef(td.eq/derive)]
        ast/Cmp -> [DerivedTypeDef(td.cmp/derive)]
        ast/Add -> [DerivedTypeDef(td.add/derive)]
    Struct-context(sd) | sd.name == nm ->
      match k
        Show    -> [DerivedStructDef(sd.show/derive)]
        ast/Eq  -> [DerivedStructDef(sd.eq/derive)]
        ast/Cmp -> [DerivedStructDef(sd.cmp/derive)]
        ast/Add -> [DerivedStructDef(sd.add/derive)]
    _ -> []
// Drop repeated kinds (`derive(show, show)`) keeping first occurrences.
fun dedup-kinds(ks)
  ks.foldl([]) fn(acc, k)
    if acc.any(fn(c) c.derivable/name == k.derivable/name) then acc else acc ++ [k]

// True when the matched definition has a function/tuple-typed field, which
// parses to the empty-name sentinel: derived show/eq/add calls on it may
// not resolve. Surfaced as an info log at the directive.
fun context-has-anon-field(st, nm)
  match st
    Type-context(td) | td.name == nm ->
      td.type-cons.any(fn(c) c.args.any(fn(f) f.ty.name.is-empty))
    Struct-context(sd) | sd.name == nm ->
      sd.fields.any(fn(f) f.ty.name.is-empty)
    _ -> False

// Identity of a derived definition for cross-directive deduplication: the
// first line of its generated code (`pub fun nm/show(...)`).
fun derived-key(d)
  match d
    DerivedTypeDef(code) -> match code.lines
      Cons(h, _) -> Just("type:" ++ h)
      Nil -> Nothing
    DerivedStructDef(code) -> match code.lines
      Cons(h, _) -> Just("struct:" ++ h)
      Nil -> Nothing
    _ -> Nothing

fun dedup-derived(out, seen : list<string>)
  out.foldl((seen, [])) fn((sn, acc), d)
    match d.derived-key
      Just(key) ->
        if sn.contains(key) then (sn, acc) else (Cons(key, sn), Cons(d, acc))
      Nothing -> (sn, Cons(d, acc))

fun match-step(st : def-context, d : definition, cli : list<derivable>)
  match d
    Type-def(td, _) ->
      ([d], Type-context(td))
    Struct-def(sd, _) ->
      ([d], Struct-context(sd))
    Derive-line(ix, nm, ds, rawline) ->
      val requested0 =
        if cli.is-empty then ds
        else ds.filter(fn(k) cli.any(fn(c) c.derivable/name == k.derivable/name))
      val requested = requested0.dedup-kinds()
      if requested.length != requested0.length then
        log-info("line " ++ (ix + 1).show ++ ": // " ++ nm ++ ".derive(...) repeats a kind; duplicates skipped")
      if ds.is-empty then
        log-info("line " ++ (ix + 1).show ++ ": // " ++ nm ++ ".derive(...) names no known derivable (" ++ all-derivables.map(derivable/name).join(", ") ++ ")")
      if requested.any(fn(k) k.derivable/name == "show" || k.derivable/name == "eq") && st.context-has-anon-field(nm) then
        log-info("line " ++ (ix + 1).show ++ ": " ++ nm ++ " has a function/tuple-typed field; derived code may not typecheck")
      val derived = requested.flatmap(fn(k) derive-one(st, k, ix, nm))
      if derived.is-empty.not then
        log-debug("line " ++ (ix + 1).show ++ ": derived " ++ requested.map(derivable/name).join(", ") ++ " for " ++ nm)
      if derived.is-empty && requested.is-empty.not then
        log-derive-miss(st, ix, nm)
      val leftover =
        if derived.is-empty then [Other(rawline)]
        else
          val kept = derive-raw(rawline).split(",").map(fn(s) s.trim)
            .filter(fn(s) s.is-empty.not)
            .filter(fn(s) kind-kept(s, requested))
          if kept.is-empty then [] else [Other("// %1.derive(%2)"%^[nm, kept.join(", ")])]
      (leftover ++ derived, st)
    other ->
      ([other], st)

// A directive that names a derivable but produces nothing: either no type or
// struct precedes it, or the name does not match the nearest preceding one.
fun log-derive-miss(st : def-context, ix : int, nm : string)
  val msg = "line " ++ (ix + 1).show ++ ": // " ++ nm ++ ".derive(...) derives nothing"
  match st
    No-context -> log-info(msg ++ ": no type or struct precedes it")
    Type-context(td) -> log-info(msg ++ ": the preceding type is " ++ td.name)
    Struct-context(sd) -> log-info(msg ++ ": the preceding struct is " ++ sd.name)

pub fun match-derive(defs : list<definition>, cli : list<derivable>)
  val (_, _, rev) = defs.foldl((No-context, [], [])) fn((st, seen, acc), d)
    val (out, next-st) = match-step(st, d, cli)
    val (seen', fresh-rev) = out.dedup-derived(seen)
    (next-st, seen', fresh-rev.reverse.foldl(acc) fn(a, x) Cons(x, a))
  rev.reverse
// Trailing whitespace only: a plain trim would also eat leading blank
// lines of the source file.
fun trim-end(s : string) : string
  fun drop-ws(cs)
    match cs
      Cons(c, rest) -> if c == ' ' || c == '\t' || c == '\n' || c == '\r' then drop-ws(rest) else cs
      Nil -> Nil
  drop-ws(s.list.reverse).reverse.string

pub fun reassemble(defs : list<definition>) : string
  fun piece(d : definition, prev-derived : bool) : (string, bool)
    val is-derived = match d
      DerivedTypeDef(_)    -> True
      DerivedStructDef(_)  -> True
      _                          -> False

    val s = match d
      Type-def(_data, block)                    -> block ++ "\n"
      Struct-def(_data, block)                  -> block ++ "\n"
      DerivedTypeDef(code)                      -> code  ++ "\n"
      DerivedStructDef(code)                    -> code  ++ "\n"
      Derive-line(_line, _name, _ds, _rawline)  -> ""
      Other(content)                            -> content ++ "\n"
    ((if is-derived && prev-derived then "\n" else "") ++ s, is-derived)
  val (_, lines) = defs.foldl((False, [])) fn((prev, acc), d)
    val (s, cur) = piece(d, prev)
    (cur, Cons(s, acc))
  lines.reverse.join("").trim-end ++ "\n"

pub fun process-file(fname : string, cli : list<derivable>)
  val defs    = scan-file(fname)
  val matched = match-derive(defs, cli)
  reassemble(matched)
