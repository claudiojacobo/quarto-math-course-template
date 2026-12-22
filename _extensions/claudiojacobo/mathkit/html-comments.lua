--[[
html-comments.lua — an HTML comment in a source file stays in the source file.

    <!-- the answer is 42; check the sign -->

In LaTeX a comment (%) never reaches the reader. In Markdown it does: Pandoc
copies <!-- … --> into the web page, where it isn't shown but anyone can read
it in the page's source. So comments are taken out of web pages and slides.
(A PDF never had them.)

Kept, because they aren't the author's notes:
  • Quarto's own markers (<!-- quarto-… -->), and <!-- more -->, which says
    where a listing's excerpt of the page ends;
  • anything inside a <script>, <style> or <textarea> element, where "<!--" is
    that element's text;
  • a comment shown as code.

The concept map writes statements into its page from the sources, and leaves
their comments out itself (html() in concept-map.lua).
]]

if not quarto.doc.is_format("html") then return {} end

local function kept(comment)
  local text = comment:match("^<!%-%-%s*(.-)%s*%-%->$") or ""
  return text:match("^/?quarto%-") ~= nil or text == "more"
end

-- The end of the <script>, <style> or <textarea> element that starts at `at`
-- in `html`, or nil if none starts there.
local function verbatim_end(html, at)
  local name = html:match("^<(%a+)[%s>]", at)
  name = name and name:lower()
  if name ~= "script" and name ~= "style" and name ~= "textarea" then return nil end
  local _, stop = html:lower():find("</" .. name .. "%s*>", at)
  return stop or #html
end

local function strip(html)
  if not html:find("<!--", 1, true) then return html end
  local out, i = {}, 1
  while true do
    local at = html:find("<", i, true)
    if not at then out[#out + 1] = html:sub(i); break end
    out[#out + 1] = html:sub(i, at - 1)
    local stop = verbatim_end(html, at)
    if stop then
      out[#out + 1] = html:sub(at, stop)
    elseif html:sub(at, at + 3) == "<!--" then
      _, stop = html:find("-->", at + 4, true)
      if not stop then out[#out + 1] = html:sub(at); break end     -- not closed here: not a comment
      local comment = html:sub(at, stop)
      if kept(comment) then out[#out + 1] = comment end
    else
      stop = at
      out[#out + 1] = "<"
    end
    i = stop + 1
  end
  return table.concat(out)
end

local function raw(el)
  if not el.format:match("^html") then return nil end
  local text = strip(el.text)
  if text == el.text then return nil end
  if not text:find("%S") then return {} end
  el.text = text
  return el
end

return { { RawBlock = raw, RawInline = raw } }
