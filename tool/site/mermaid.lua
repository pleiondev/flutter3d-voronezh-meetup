-- ```mermaid blocks become <pre class="mermaid">, which mermaid draws.
function CodeBlock(el)
  if el.classes[1] == "mermaid" then
    return pandoc.RawBlock("html", "<pre class=\"mermaid\">" .. el.text:gsub("&","&amp;"):gsub("<","&lt;") .. "</pre>")
  end
end
