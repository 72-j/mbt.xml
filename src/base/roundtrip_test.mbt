///|
/// 往返门：parse → to_xml → re-parse 字符串定点 + 树等价。
/// 语料对位 ctx.md §1 的 M0 探针八例（well-formed 族）。
/// 施工账：ctx.md §2（役M1）· §1（M0 探针）。

///|
/// 字符串定点:canonical(parse(canonical(parse(s)))) ≡ canonical(parse(s))。
/// 树等价另测(定点抓不住系统性丢节点,如全量吞注释)。
fn round_trips(source : String) -> Bool {
  try {
    let document = @base.parse(source)
    let first_pass = document.to_xml()
    let reparsed = @base.parse(first_pass)
    reparsed.to_xml() == first_pass
  } catch {
    _ => false
  }
}

///|
/// 树等价:parse(s) ≡ parse(to_xml(parse(s)))。
fn trees_survive(source : String) -> Bool {
  try {
    let document = @base.parse(source)
    let reparsed = @base.parse(document.to_xml())
    document == reparsed
  } catch {
    _ => false
  }
}

///|
test "roundtrip/nested" {
  let source = "<catalog><book><title>T1</title></book><book><title>T2</title></book></catalog>"
  assert_true(round_trips(source))
  assert_true(trees_survive(source))
}

///|
test "roundtrip/decl+doctype+entities" {
  let source = "<?xml version=\"1.0\" encoding=\"UTF-8\"?><!DOCTYPE doc [<!ENTITY greeting \"hello\">]><doc>&greeting; &amp; &lt;tag&gt;</doc>"
  let document = @base.parse(source) catch {
    _ => fail("parse failed: entity corpus must be well-formed")
  }
  assert_true(document.doctype == Some("doc"))
  assert_true(round_trips(source))
  assert_true(trees_survive(source))
}

///|
test "roundtrip/namespaces" {
  let source = "<svg:root xmlns:svg=\"http://www.w3.org/2000/svg\" xmlns=\"http://example.com/default\"><svg:child svg:attr=\"v\">t</svg:child><plain/></svg:root>"
  assert_true(round_trips(source))
  assert_true(trees_survive(source))
}

///|
test "roundtrip/cdata-comment-pi" {
  let source = "<doc><!-- note --><?printer mode=\"draft\"?><![CDATA[raw <stuff> & more]]>tail</doc>"
  assert_true(round_trips(source))
  assert_true(trees_survive(source))
}

///|
test "roundtrip/unicode-and-deep" {
  let unicode_source = "<文档 属性=\"值\">天籁 🎵 &amp; more</文档>"
  assert_true(round_trips(unicode_source))
  assert_true(trees_survive(unicode_source))
  let mut deep_source = "<root>"
  for _ in 0..<50 {
    deep_source += "<layer>"
  }
  for _ in 0..<50 {
    deep_source += "</layer>"
  }
  deep_source += "</root>"
  assert_true(round_trips(deep_source))
  assert_true(trees_survive(deep_source))
}

///|
test "roundtrip/multi-attributes-and-empty-root" {
  let source = "<a id=\"1\" class=\"x\" data-k=\"v\"/>"
  assert_true(round_trips(source))
  assert_true(trees_survive(source))
}

///|
test "roundtrip/attr-tab-lf-charref" {
  // XML 1.0 §3.3.3:属性值里字符引用解码出的真 TAB/LF 越过属性值正规化
  // 存活;序列化端必须以字符引用形回写——发字面 TAB/LF,下一轮解析即
  // 折成空格(数据内容变;保真役 1 号案:属性 TAB/LF 往返丢失)。
  let source = "<doc a=\"x&#9;y&#10;z\"/>"
  let document = @base.parse(source) catch { _ => fail("corpus must parse") }
  let attribute_value = document.root.attributes[0].value
  assert_true(attribute_value.contains("\t"))
  assert_true(attribute_value.contains("\n"))
  let serialized = document.to_xml()
  // 回写必须是字符引用形(字面形会被下一轮正规化折成空格)
  assert_true(serialized.contains("&#9;"))
  assert_true(serialized.contains("&#10;"))
  let reparsed = @base.parse(serialized) catch {
    _ => fail("reserialize must parse")
  }
  assert_eq(reparsed.root.attributes[0].value, attribute_value)
}
