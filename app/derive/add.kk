module app/derive/add

import app/derive/ast

import util

//========================================
// Add (Num) deriving
//========================================
// Derives `type-name/add(x, y) : type-name` and the operator
// `type-name/(+)`.
//
// For type constructors: `Ctor(a1, a2) + Ctor(b1, b2)` -> `Ctor(a1+b1, a2+b2)`.
// For structs: field-wise addition, `x.f1 + y.f1, x.f2 + y.f2, ...`.
// Self-referential fields use the type's own derived add.

fun derive-add-header(nm : string, tvs : list<string>)
  val short-name = nm.derived-short("add")
  val arg1 = short-name ++ "_1"
  val arg2 = short-name ++ "_2"
  val type-name = nm.type-name-of(tvs)
  val constraints =
    if tvs.is-empty then "" else
      ", " ++ tvs.map("?%1/add : (%1, %1) -> _ %1"%^[_]).join(", ")

  "pub fun %1/add(%2 : %3, %4 : %3%5) : _ %3\n"%^[
    nm, arg1,
    type-name, arg2,
    constraints
  ]

fun derive-add-op-header(nm : string, tvs : list<string>)
  val type-name = nm.type-name-of(tvs)
  val constraints =
    if tvs.is-empty then "" else
      ", " ++ tvs.map("?%1/add : (%1, %1) -> _ %1"%^[_]).join(", ")

  "pub fun %1/(+)(x : %2, y : %2%3) : _ %2\n"%^[nm, type-name, constraints]

pub fun type-data/add/derive(Type-data(nm, tvs, tcs))
  val short-name = nm.derived-short("add")
  val arg1 = short-name ++ "_1"
  val arg2 = short-name ++ "_2"
  val header = derive-add-header(nm, tvs)
  val op-header = derive-add-op-header(nm, tvs)
  fun var-add(i : int, field-ty : ty) : string
    val xi = arg1 ++ i.show
    val yi = arg2 ++ i.show
    if field-ty.name == nm || tvs.contains(field-ty.name)
      then "%1/add(%2, %3)"%^[field-ty.name, xi, yi]
      else "%1 + %2"%^[xi, yi]
  fun make-var-add(n : int, args : list<field>) : string
    if n == 0 then "" else
      args.map-indexed(fn(ix, Field(_, fty)) var-add(ix + 1, fty)).join(", ")
  fun make-branch(c : type-con)
    val args = c.type-con/args
    val n = args.length
    val xs = var-list(n, arg1)
    val ys = var-list(n, arg2)
    val pat = if n == 0
      then "(%1, %1)"%^[c.name]
      else "(%1(%2), %1(%3))"%^[c.name, xs, ys]
    val body = if n == 0
      then c.name
      else "%1(%2)"%^[c.name, make-var-add(n, args)]
    "    %1 -> %2"%^[pat, body]

  // Fallback: cross-constructor pairs have no meaningful sum. The branch
  // pattern variables are not in scope in the wildcard arm (an earlier
  // version referenced them and generated unbound identifiers), so return
  // the first operand unchanged to keep the match exhaustive and total.
  header
  ++ "  match (%1, %2)\n"%^[arg1, arg2]
  ++ tcs.map(make-branch).join("\n") ++ "\n"
  ++ "    _ -> " ++ arg1 ++ "\n"
  ++ "\n"
  ++ op-header
  ++ "  %1/add(x, y)"%^[nm]

pub fun struct-data/add/derive(Struct-data(nm, tvs, fs))
  val short-name = nm.derived-short("add")
  val arg1 = short-name ++ "_1"
  val arg2 = short-name ++ "_2"
  val header = derive-add-header(nm, tvs)
  val op-header = derive-add-op-header(nm, tvs)
  val body = fs.map(fn(Field(fn_name, fty))
      if fty.name == nm || tvs.contains(fty.name)
        then "%1/add(%2.%3, %4.%3)"%^[fty.name, arg1, fn_name, arg2]
        else "%1.%3 + %2.%3"%^[arg1, arg2, fn_name]
    ).join(", ")

  "%1  %2(%3)\n\n%4  %5/add(x, y)"%^[header, nm.capitalize, body, op-header, nm]