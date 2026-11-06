///|
/// 文档 → 规范 XML 串:声明/DOCTYPE 在前,根元素无子时自闭合,
/// 文本与属性值转义,CDATA/注释/PI 原形发。
/// 合同:对 parse 产物往返等价(字符串定点);手搭树的非法值不在此校验。
pub fn Document::to_xml(self : Document) -> String {
  let buffer = StringBuilder()
  match self.decl {
    Some(declaration) => buffer.write_string(decl_to_string(declaration))
    None => ()
  }
  match self.doctype {
    Some(name) => {
      buffer.write_string("<!DOCTYPE ")
      buffer.write_string(name)
      buffer.write_string(">")
    }
    None => ()
  }
  for node in self.prologue {
    emit_node(buffer, node)
  }
  emit_element(buffer, self.root)
  for node in self.epilogue {
    emit_node(buffer, node)
  }
  buffer.to_string()
}

///|
/// 声明行(属性序 version → encoding → standalone,与底座解析形对位)。
fn decl_to_string(declaration : XmlDecl) -> String {
  let buffer = StringBuilder()
  buffer.write_string("<?xml version=\"")
  buffer.write_string(declaration.version)
  buffer.write_string("\"")
  match declaration.encoding {
    Some(encoding) => {
      buffer.write_string(" encoding=\"")
      buffer.write_string(encoding)
      buffer.write_string("\"")
    }
    None => ()
  }
  match declaration.standalone {
    Some(standalone) => {
      buffer.write_string(" standalone=\"")
      buffer.write_string(standalone)
      buffer.write_string("\"")
    }
    None => ()
  }
  buffer.write_string("?>")
  buffer.to_string()
}

///|
/// 属性值转义(属性位专属,与通用 escape 分立):通用五字符 + CR 外,
/// TAB/LF 亦须字符引用形——XML 1.0 §3.3.3 属性值正规化把**字面**
/// TAB/LF/CR 折为空格,唯有字符引用解码出的真字符可越过正规化存活;
/// 回写若发字面 TAB/LF,下一轮解析即折成空格(往返破,数据内容变)。
/// 上游 escape 恰缺此两形(2026-11-07 保真役,问题报告 1 号案)。
fn escape_attribute(text : String) -> String {
  let buf = StringBuilder()
  for c in text {
    match c {
      '<' => buf.write_string("&lt;")
      '>' => buf.write_string("&gt;")
      '&' => buf.write_string("&amp;")
      '"' => buf.write_string("&quot;")
      '\'' => buf.write_string("&apos;")
      '\r' => buf.write_string("&#13;")
      '\t' => buf.write_string("&#9;")
      '\n' => buf.write_string("&#10;")
      _ => buf.write_char(c)
    }
  }
  buf.to_string()
}

///|
fn emit_element(buffer : StringBuilder, element : Element) -> Unit {
  buffer.write_string("<")
  buffer.write_string(element.name.qualified_name)
  for attribute in element.attributes {
    buffer.write_string(" ")
    buffer.write_string(attribute.name.qualified_name)
    buffer.write_string("=\"")
    buffer.write_string(escape_attribute(attribute.value))
    buffer.write_string("\"")
  }
  if element.children.length() == 0 {
    buffer.write_string("/>")
  } else {
    buffer.write_string(">")
    for child in element.children {
      emit_node(buffer, child)
    }
    buffer.write_string("</")
    buffer.write_string(element.name.qualified_name)
    buffer.write_string(">")
  }
}

///|
fn emit_node(buffer : StringBuilder, node : Node) -> Unit {
  match node {
    Node::Element(element) => emit_element(buffer, element)
    Node::Text(content) => buffer.write_string(@xml.escape(content))
    Node::CData(content) => {
      buffer.write_string("<![CDATA[")
      buffer.write_string(content)
      buffer.write_string("]]>")
    }
    Node::Comment(content) => {
      buffer.write_string("<!--")
      buffer.write_string(content)
      buffer.write_string("-->")
    }
    Node::PI(target~, data~) => {
      buffer.write_string("<?")
      buffer.write_string(target)
      buffer.write_string(" ")
      buffer.write_string(data)
      buffer.write_string("?>")
    }
  }
}
