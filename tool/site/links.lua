-- Links of a README or walkthrough as they work on the site: the markdown
-- files become index.html and walkthrough.html, and a page that came from
-- docs/ (metadata prefix "docs/") gets its relative paths from the game folder.
local prefix = ""

local function rewrite(target)
  if target:match("^%a[%w+.-]*:") or target:match("^#") or target:match("^/") then
    return target
  end
  local path, frag = target:match("^([^#]*)(#?.*)$")
  path = prefix .. path
  path = path:gsub("^docs/%.%./", "")
  if path == "README.md" then
    path = "index.html"
  elseif path == "docs/WALKTHROUGH.md" then
    path = "walkthrough.html"
  end
  return path .. frag
end

function Pandoc(doc)
  prefix = pandoc.utils.stringify(doc.meta.prefix or "")
  return doc:walk({
    Link = function(el) el.target = rewrite(el.target); return el end,
    Image = function(el) el.src = rewrite(el.src); return el end,
  })
end
