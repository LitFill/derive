module sample

pub type boolean
  Benar
  Salah
  Mungkin

pub fun boolean/show(bo__derived_show : boolean)
  match bo__derived_show
    Benar -> "Benar"
    Salah -> "Salah"
    Mungkin -> "Mungkin"

pub fun boolean/eq(bo__derived_eq_1 : boolean, bo__derived_eq_2 : boolean)
  match (bo__derived_eq_1, bo__derived_eq_2)
    (Benar, Benar) -> True
    (Salah, Salah) -> True
    (Mungkin, Mungkin) -> True
    _ -> False

pub fun boolean/(==)(x : boolean, y : boolean)
  boolean/eq(x, y)

pub fun boolean/cmp(bo__derived_cmp_1 : boolean, bo__derived_cmp_2 : boolean)
  match (bo__derived_cmp_1, bo__derived_cmp_2)
    (Benar, Benar) -> Eq
    (Benar, Salah) -> Lt
    (Benar, Mungkin) -> Lt
    (Salah, Salah) -> Eq
    (Salah, Mungkin) -> Lt
    (Mungkin, Mungkin) -> Eq

pub fun boolean/(<=>)(x : boolean, y : boolean)
  boolean/cmp(x, y)

pub fun boolean/add(bo__derived_add_1 : boolean, bo__derived_add_2 : boolean) : boolean
  match (bo__derived_add_1, bo__derived_add_2)
    Benar, Benar -> Benar
    Salah, Salah -> Salah
    Mungkin, Mungkin -> Mungkin

pub fun boolean/(+)(x : boolean, y : boolean) : boolean
  boolean/add(x, y)

struct vector3
  x : int
  y : int
  v : int

pub fun vector3/show(ve__derived_show : vector3)
  "Vector3("
  ++ "x=" ++ ve__derived_show.x.show ++ ", "
  ++ "y=" ++ ve__derived_show.y.show ++ ", "
  ++ "v=" ++ ve__derived_show.v.show
  ++ ")"

pub fun vector3/eq(ve__derived_eq_1 : vector3, ve__derived_eq_2 : vector3)
  ve__derived_eq_1.x == ve__derived_eq_2.x
  && ve__derived_eq_1.y == ve__derived_eq_2.y
  && ve__derived_eq_1.v == ve__derived_eq_2.v

pub fun vector3/(==)(x : vector3, y : vector3)
  vector3/eq(x, y)

pub fun vector3/cmp(ve__derived_cmp_1 : vector3, ve__derived_cmp_2 : vector3)
  match int/cmp(ve__derived_cmp_1.x, ve__derived_cmp_2.x)
    Lt -> Lt
    Gt -> Gt
    Eq -> match int/cmp(ve__derived_cmp_1.y, ve__derived_cmp_2.y)
            Lt -> Lt
            Gt -> Gt
            Eq -> int/cmp(ve__derived_cmp_1.v, ve__derived_cmp_2.v)

pub fun vector3/(<=>)(x : vector3, y : vector3)
  vector3/cmp(x, y)

pub fun vector3/add(ve__derived_add_1 : vector3, ve__derived_add_2 : vector3) : vector3
  vector3(ve__derived_add_1.x + ve__derived_add_2.x, ve__derived_add_1.y + ve__derived_add_2.y, ve__derived_add_1.v + ve__derived_add_2.v)

pub fun vector3/(+)(x : vector3, y : vector3) : vector3
  vector3/add(x, y)

struct nelist<a>
  head : a
  tail : list<a>

pub fun nelist/show(ne__derived_show : nelist<a>, ?a/show : a -> e string)
  "Nelist("
  ++ "head=" ++ ne__derived_show.head.show ++ ", "
  ++ "tail=" ++ ne__derived_show.tail.show
  ++ ")"

pub fun nelist/eq(ne__derived_eq_1 : nelist<a>, ne__derived_eq_2 : nelist<a>, ?a/(==) : (a, a) -> e bool)
  ne__derived_eq_1.head == ne__derived_eq_2.head
  && ne__derived_eq_1.tail == ne__derived_eq_2.tail

pub fun nelist/(==)(x : nelist<a>, y : nelist<a>, ?a/(==) : (a, a) -> e bool)
  nelist/eq(x, y)

pub fun nelist/cmp(ne__derived_cmp_1 : nelist<a>, ne__derived_cmp_2 : nelist<a>, ?a/cmp : (a, a) -> e order)
  match a/cmp(ne__derived_cmp_1.head, ne__derived_cmp_2.head)
    Lt -> Lt
    Gt -> Gt
    Eq -> list/cmp(ne__derived_cmp_1.tail, ne__derived_cmp_2.tail)

pub fun nelist/(<=>)(x : nelist<a>, y : nelist<a>, ?a/cmp : (a, a) -> e order)
  nelist/cmp(x, y)

pub fun nelist/add(ne__derived_add_1 : nelist<a>, ne__derived_add_2 : nelist<a>, ?a/add : (a, a) -> e a) : nelist<a>
  nelist(ne__derived_add_1.head + ne__derived_add_2.head, ne__derived_add_1.tail + ne__derived_add_2.tail)

pub fun nelist/(+)(x : nelist<a>, y : nelist<a>, ?a/add : (a, a) -> e a) : nelist<a>
  nelist/add(x, y)

type alist<a, b>
  Nil
  Cons(x : tmap<a, b>, xs : alist<a, b>)

pub fun alist/show(al__derived_show : alist<a, b>, ?a/show : a -> e string, ?b/show : b -> e string)
  match al__derived_show
    Nil -> "Nil"
    Cons(x, xs) -> "Cons(x=" ++ x.show ++ ", xs=" ++ xs.show ++ ")"

pub fun alist/eq(al__derived_eq_1 : alist<a, b>, al__derived_eq_2 : alist<a, b>, ?a/(==) : (a, a) -> e bool, ?b/(==) : (b, b) -> e bool)
  match (al__derived_eq_1, al__derived_eq_2)
    (Nil, Nil) -> True
    (Cons(al__derived_eq_11, al__derived_eq_12), Cons(al__derived_eq_21, al__derived_eq_22)) -> al__derived_eq_11 == al__derived_eq_21 && alist/eq(al__derived_eq_12, al__derived_eq_22)
    _ -> False

pub fun alist/(==)(x : alist<a, b>, y : alist<a, b>, ?a/(==) : (a, a) -> e bool, ?b/(==) : (b, b) -> e bool)
  alist/eq(x, y)

pub fun alist/cmp(al__derived_cmp_1 : alist<a, b>, al__derived_cmp_2 : alist<a, b>, ?a/cmp : (a, a) -> e order, ?b/cmp : (b, b) -> e order)
  match (al__derived_cmp_1, al__derived_cmp_2)
    (Nil, Nil) -> Eq
    (Nil, Cons(al__derived_cmp_21, al__derived_cmp_22)) -> Lt
    (Cons(al__derived_cmp_11, al__derived_cmp_12), Cons(al__derived_cmp_21, al__derived_cmp_22)) -> match tmap/cmp(al__derived_cmp_11, al__derived_cmp_21)
        Lt -> Lt
        Gt -> Gt
        Eq -> alist/cmp(al__derived_cmp_12, al__derived_cmp_22)

pub fun alist/(<=>)(x : alist<a, b>, y : alist<a, b>, ?a/cmp : (a, a) -> e order, ?b/cmp : (b, b) -> e order)
  alist/cmp(x, y)

pub fun alist/add(al__derived_add_1 : alist<a, b>, al__derived_add_2 : alist<a, b>, ?a/add : (a, a) -> e a, ?b/add : (b, b) -> e b) : alist<a, b>
  match (al__derived_add_1, al__derived_add_2)
    Nil, Nil -> Nil
    Cons(al__derived_add_11, al__derived_add_12), Cons(al__derived_add_11, al__derived_add_12) -> Cons(al__derived_add_11 + al__derived_add_21, alist/add(al__derived_add_12, al__derived_add_22))

pub fun alist/(+)(x : alist<a, b>, y : alist<a, b>, ?a/add : (a, a) -> e a, ?b/add : (b, b) -> e b) : alist<a, b>
  alist/add(x, y)

struct tmap<a, b>
  front : a
  back  : b

pub fun tmap/show(tm__derived_show : tmap<a, b>, ?a/show : a -> e string, ?b/show : b -> e string)
  "Tmap("
  ++ "front=" ++ tm__derived_show.front.show ++ ", "
  ++ "back=" ++ tm__derived_show.back.show
  ++ ")"

pub fun tmap/eq(tm__derived_eq_1 : tmap<a, b>, tm__derived_eq_2 : tmap<a, b>, ?a/(==) : (a, a) -> e bool, ?b/(==) : (b, b) -> e bool)
  tm__derived_eq_1.front == tm__derived_eq_2.front
  && tm__derived_eq_1.back == tm__derived_eq_2.back

pub fun tmap/(==)(x : tmap<a, b>, y : tmap<a, b>, ?a/(==) : (a, a) -> e bool, ?b/(==) : (b, b) -> e bool)
  tmap/eq(x, y)

pub fun tmap/cmp(tm__derived_cmp_1 : tmap<a, b>, tm__derived_cmp_2 : tmap<a, b>, ?a/cmp : (a, a) -> e order, ?b/cmp : (b, b) -> e order)
  match a/cmp(tm__derived_cmp_1.front, tm__derived_cmp_2.front)
    Lt -> Lt
    Gt -> Gt
    Eq -> b/cmp(tm__derived_cmp_1.back, tm__derived_cmp_2.back)

pub fun tmap/(<=>)(x : tmap<a, b>, y : tmap<a, b>, ?a/cmp : (a, a) -> e order, ?b/cmp : (b, b) -> e order)
  tmap/cmp(x, y)

pub fun tmap/add(tm__derived_add_1 : tmap<a, b>, tm__derived_add_2 : tmap<a, b>, ?a/add : (a, a) -> e a, ?b/add : (b, b) -> e b) : tmap<a, b>
  tmap(tm__derived_add_1.front + tm__derived_add_2.front, tm__derived_add_1.back + tm__derived_add_2.back)

pub fun tmap/(+)(x : tmap<a, b>, y : tmap<a, b>, ?a/add : (a, a) -> e a, ?b/add : (b, b) -> e b) : tmap<a, b>
  tmap/add(x, y)

struct extra-long-tuple<a, b, c, d, e, f, g, h>
  alice : a
  bob : b
  charlie : c
  daniel : d
  edward : e
  frank : f
  gordon : g
  henry : h

pub fun extra-long-tuple/show(ex__derived_show : extra-long-tuple<a, b, c, d, e, f, g, h>, ?a/show : a -> e string, ?b/show : b -> e string, ?c/show : c -> e string, ?d/show : d -> e string, ?e/show : e -> e string, ?f/show : f -> e string, ?g/show : g -> e string, ?h/show : h -> e string)
  "Extra-long-tuple("
  ++ "alice=" ++ ex__derived_show.alice.show ++ ", "
  ++ "bob=" ++ ex__derived_show.bob.show ++ ", "
  ++ "charlie=" ++ ex__derived_show.charlie.show ++ ", "
  ++ "daniel=" ++ ex__derived_show.daniel.show ++ ", "
  ++ "edward=" ++ ex__derived_show.edward.show ++ ", "
  ++ "frank=" ++ ex__derived_show.frank.show ++ ", "
  ++ "gordon=" ++ ex__derived_show.gordon.show ++ ", "
  ++ "henry=" ++ ex__derived_show.henry.show
  ++ ")"

pub fun extra-long-tuple/eq(ex__derived_eq_1 : extra-long-tuple<a, b, c, d, e, f, g, h>, ex__derived_eq_2 : extra-long-tuple<a, b, c, d, e, f, g, h>, ?a/(==) : (a, a) -> e bool, ?b/(==) : (b, b) -> e bool, ?c/(==) : (c, c) -> e bool, ?d/(==) : (d, d) -> e bool, ?e/(==) : (e, e) -> e bool, ?f/(==) : (f, f) -> e bool, ?g/(==) : (g, g) -> e bool, ?h/(==) : (h, h) -> e bool)
  ex__derived_eq_1.alice == ex__derived_eq_2.alice
  && ex__derived_eq_1.bob == ex__derived_eq_2.bob
  && ex__derived_eq_1.charlie == ex__derived_eq_2.charlie
  && ex__derived_eq_1.daniel == ex__derived_eq_2.daniel
  && ex__derived_eq_1.edward == ex__derived_eq_2.edward
  && ex__derived_eq_1.frank == ex__derived_eq_2.frank
  && ex__derived_eq_1.gordon == ex__derived_eq_2.gordon
  && ex__derived_eq_1.henry == ex__derived_eq_2.henry

pub fun extra-long-tuple/(==)(x : extra-long-tuple<a, b, c, d, e, f, g, h>, y : extra-long-tuple<a, b, c, d, e, f, g, h>, ?a/(==) : (a, a) -> e bool, ?b/(==) : (b, b) -> e bool, ?c/(==) : (c, c) -> e bool, ?d/(==) : (d, d) -> e bool, ?e/(==) : (e, e) -> e bool, ?f/(==) : (f, f) -> e bool, ?g/(==) : (g, g) -> e bool, ?h/(==) : (h, h) -> e bool)
  extra-long-tuple/eq(x, y)

pub fun extra-long-tuple/cmp(ex__derived_cmp_1 : extra-long-tuple<a, b, c, d, e, f, g, h>, ex__derived_cmp_2 : extra-long-tuple<a, b, c, d, e, f, g, h>, ?a/cmp : (a, a) -> e order, ?b/cmp : (b, b) -> e order, ?c/cmp : (c, c) -> e order, ?d/cmp : (d, d) -> e order, ?e/cmp : (e, e) -> e order, ?f/cmp : (f, f) -> e order, ?g/cmp : (g, g) -> e order, ?h/cmp : (h, h) -> e order)
  match a/cmp(ex__derived_cmp_1.alice, ex__derived_cmp_2.alice)
    Lt -> Lt
    Gt -> Gt
    Eq -> match b/cmp(ex__derived_cmp_1.bob, ex__derived_cmp_2.bob)
            Lt -> Lt
            Gt -> Gt
            Eq -> match c/cmp(ex__derived_cmp_1.charlie, ex__derived_cmp_2.charlie)
                        Lt -> Lt
                        Gt -> Gt
                        Eq -> match d/cmp(ex__derived_cmp_1.daniel, ex__derived_cmp_2.daniel)
                                        Lt -> Lt
                                        Gt -> Gt
                                        Eq -> match e/cmp(ex__derived_cmp_1.edward, ex__derived_cmp_2.edward)
                                                            Lt -> Lt
                                                            Gt -> Gt
                                                            Eq -> match f/cmp(ex__derived_cmp_1.frank, ex__derived_cmp_2.frank)
                                                                                    Lt -> Lt
                                                                                    Gt -> Gt
                                                                                    Eq -> match g/cmp(ex__derived_cmp_1.gordon, ex__derived_cmp_2.gordon)
                                                                                                                Lt -> Lt
                                                                                                                Gt -> Gt
                                                                                                                Eq -> h/cmp(ex__derived_cmp_1.henry, ex__derived_cmp_2.henry)

pub fun extra-long-tuple/(<=>)(x : extra-long-tuple<a, b, c, d, e, f, g, h>, y : extra-long-tuple<a, b, c, d, e, f, g, h>, ?a/cmp : (a, a) -> e order, ?b/cmp : (b, b) -> e order, ?c/cmp : (c, c) -> e order, ?d/cmp : (d, d) -> e order, ?e/cmp : (e, e) -> e order, ?f/cmp : (f, f) -> e order, ?g/cmp : (g, g) -> e order, ?h/cmp : (h, h) -> e order)
  extra-long-tuple/cmp(x, y)

pub fun extra-long-tuple/add(ex__derived_add_1 : extra-long-tuple<a, b, c, d, e, f, g, h>, ex__derived_add_2 : extra-long-tuple<a, b, c, d, e, f, g, h>, ?a/add : (a, a) -> e a, ?b/add : (b, b) -> e b, ?c/add : (c, c) -> e c, ?d/add : (d, d) -> e d, ?e/add : (e, e) -> e e, ?f/add : (f, f) -> e f, ?g/add : (g, g) -> e g, ?h/add : (h, h) -> e h) : extra-long-tuple<a, b, c, d, e, f, g, h>
  extra-long-tuple(ex__derived_add_1.alice + ex__derived_add_2.alice, ex__derived_add_1.bob + ex__derived_add_2.bob, ex__derived_add_1.charlie + ex__derived_add_2.charlie, ex__derived_add_1.daniel + ex__derived_add_2.daniel, ex__derived_add_1.edward + ex__derived_add_2.edward, ex__derived_add_1.frank + ex__derived_add_2.frank, ex__derived_add_1.gordon + ex__derived_add_2.gordon, ex__derived_add_1.henry + ex__derived_add_2.henry)

pub fun extra-long-tuple/(+)(x : extra-long-tuple<a, b, c, d, e, f, g, h>, y : extra-long-tuple<a, b, c, d, e, f, g, h>, ?a/add : (a, a) -> e a, ?b/add : (b, b) -> e b, ?c/add : (c, c) -> e c, ?d/add : (d, d) -> e d, ?e/add : (e, e) -> e e, ?f/add : (f, f) -> e f, ?g/add : (g, g) -> e g, ?h/add : (h, h) -> e h) : extra-long-tuple<a, b, c, d, e, f, g, h>
  extra-long-tuple/add(x, y)

fun bool/dec(lf, rg, ?cond)
  if cond then lf else rg

fun bool/(#)(lf, rg, ?cond) bool/dec(lf, rg, cond)

fun cek-dec()
  val cond = 1 > 0
  "True" # "False"

pub value struct newtype(value : int)

pub fun newtype/show(ne__derived_show : newtype)
  "Newtype("
  ++ "value=" ++ ne__derived_show.value.show
  ++ ")"

pub fun newtype/eq(ne__derived_eq_1 : newtype, ne__derived_eq_2 : newtype)
  ne__derived_eq_1.value == ne__derived_eq_2.value

pub fun newtype/(==)(x : newtype, y : newtype)
  newtype/eq(x, y)

pub fun newtype/cmp(ne__derived_cmp_1 : newtype, ne__derived_cmp_2 : newtype)
  int/cmp(ne__derived_cmp_1.value, ne__derived_cmp_2.value)

pub fun newtype/(<=>)(x : newtype, y : newtype)
  newtype/cmp(x, y)

pub fun newtype/add(ne__derived_add_1 : newtype, ne__derived_add_2 : newtype) : newtype
  newtype(ne__derived_add_1.value + ne__derived_add_2.value)

pub fun newtype/(+)(x : newtype, y : newtype) : newtype
  newtype/add(x, y)
