discard """
  cmd: "nim cpp $file"
"""

import std/tables

type
  CppHandle {.importcpp: "CppHandle", header: "tresetloc_importcpp.h", bycopy.} = object
    p {.importcpp: "ptr".}: pointer

  CppNonZero {.importcpp: "CppNonZero", header: "tresetloc_importcpp.h", bycopy.} = object
    val {.importcpp: "val".}: cint

  CppNonAssignable {.importcpp: "CppNonAssignable", header: "tresetloc_importcpp.h".} = object
    tag {.importcpp: "tag".}: cint

  CppCustomNew {.importcpp: "CppCustomNew", header: "tresetloc_importcpp.h", inheritable.} = object
    v {.importcpp: "v".}: cint

type
  WrapperObj = object
    id: int
    h: CppHandle
    nz: CppNonZero

  OwnedObj = object
    s: string
    nz: CppNonZero

  NonAssignableHolder = object
    id: int
    na: CppNonAssignable

  InheritCustomNew = object of CppCustomNew
    extra: int

proc clearObj(w: var WrapperObj) =
  w = default(WrapperObj)

proc clearArr(a: var array[3, CppNonZero]) =
  a = default(array[3, CppNonZero])

proc retArr(): array[3, CppNonZero] =
  result[1].val = 500

proc main() =
  # 1. Table[K, CppType] resizing (setLen -> xu.p.data[i] = default(KeyValuePair))
  block:
    # Poison recycled heap memory of identical element size (rightSize(64) == 128 slots)
    var poison = initTable[uint32, uint64](64)
    for i in 1'u32 .. 10'u32:
      poison[i] = 0xDEAD'u64
    poison = initTable[uint32, uint64]()

    var t = initTable[uint32, CppHandle]()
    for i in 1'u32 .. 50'u32:
      var h: CppHandle
      h.p = cast[pointer](uint(i * 16))
      t[i] = h
    doAssert t.len == 50
    for i in 1'u32 .. 50'u32:
      doAssert i in t
      doAssert t[i].p == cast[pointer](uint(i * 16))
    doAssert 999'u32 notin t

  # 2. Object containing importcpp fields: default(), var param, partial constructor
  block:
    var w = WrapperObj(id: 42)
    w.nz.val = 999
    w = default(WrapperObj)
    doAssert w.id == 0 and w.nz.val == 123

    w.id = 11
    w.nz.val = 22
    clearObj(w)
    doAssert w.id == 0 and w.nz.val == 123

    w.nz.val = 888
    w = WrapperObj(id: 7)
    doAssert w.id == 7 and w.nz.val == 123

  # 3. move() / wasMoved() resets Nim-owned fields alongside importcpp fields
  block:
    var dyn = "heap_string_"
    for k in 0 .. 15: dyn.add($k)
    var a = OwnedObj(s: dyn)
    a.nz.val = 55
    var b = move(a)
    doAssert a.s.len == 0 and a.nz.val == 123
    doAssert b.s == dyn and b.nz.val == 55

  # 4. Arrays of importcpp types: local, non-zero bounds, 2D, var param, return, seq
  block:
    var a: array[3, CppNonZero]
    a[0].val = 1; a[1].val = 2; a[2].val = 3
    clearArr(a)
    doAssert a[0].val == 123 and a[1].val == 123 and a[2].val == 123

    var r: array[1..3, CppNonZero]
    r[1].val = 1; r[2].val = 2; r[3].val = 3
    r = default(array[1..3, CppNonZero])
    doAssert r[1].val == 123 and r[2].val == 123 and r[3].val == 123

    var a2d: array[2, array[2, CppNonZero]]
    a2d[1][1].val = 999
    a2d = default(array[2, array[2, CppNonZero]])
    doAssert a2d[0][0].val == 123 and a2d[1][1].val == 123

    let ra = retArr()
    doAssert ra[0].val == 123 and ra[1].val == 500 and ra[2].val == 123

    var sa = newSeq[array[3, CppNonZero]](10)
    doAssert sa[9][2].val == 123

  # 5. Non-assignable C++ member & class with deleted operator new
  block:
    var na: NonAssignableHolder
    na.id = 42
    na.na.tag = 5
    na = NonAssignableHolder(id: 7)
    doAssert na.id == 7 and na.na.tag == 99

    var cn = InheritCustomNew(extra: 9)
    cn.v = 1
    cn = default(InheritCustomNew)
    doAssert cn.extra == 0 and cn.v == 77

main()
