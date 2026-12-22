--[[
concept-map.lua — the {{< concept-map >}} shortcode: a map of a book's
definitions, theorems and examples (see "Concept map" in the README).

Reads every chapter listed under `book: chapters:` in _quarto.yml and finds
its definitions, theorems, propositions, lemmas, corollaries and examples
(divs labelled #def-…, #thm-…, …). Each becomes a node of the map, with
  • its number, as Quarto numbers it (per kind, within the chapter),
  • its title (the div's first heading) and statement,
  • its label on the map: the div's label="…" attribute if it has one,
    otherwise its title, otherwise its number ("Proposition 1.2"),
  • a link to it in the notes;
and there is an arrow from A to B when B's line [@… @…]{.uses} lists A.
concept-map.js draws the map from this data, with graph-view.js.

Exercises (#exr-…) are on the map only when they're connected: an exercise
with a .uses line of its own, or one that an item's .uses line lists (a
result students prove in the homework, say). The rest (computations, drill)
stay off. Exercises in the book's appendices (homework, practice exams) are
read too, and named after their assignment: "Homework 3, Exercise 2" (the
second exercise in the file whose title is "Homework 3"); an exercise in a
chapter is "Exercise 2.3", like the other kinds. Any item with the class
.no-map is left off.

Instructor-only content (.solution divs, and anything shown or hidden by
profile: .content-visible when-profile="instructor") is never on the map.
Content for another format is left out, as Quarto leaves it out of a web page
(.content-visible when-format="pdf", .content-hidden when-format="html", and
unless-format), and content for the web kept: a diagram written twice, with
amscd's CD for MathJax and tikz-cd for the PDF, shows once.

Labelled display equations ($$ … $$ {#eq-…}) are numbered as Quarto numbers
them, per chapter and in order ("(6.1)"), and a reference to one reads
"Equation 6.1", linked to it in the notes. So are labelled figures, tables
and listings (#fig-…, #tbl-…, #lst-…: a div, an image, a table's caption, a
cell's `label:` or `lst-label:`): "Figure 3.2", with its caption. (One
labelled inside a .solution counts in the instructor's notes but not here, so
an instructor's map could number a later one in that chapter one short.)

Code cells (```{sage}, ```{python}, …) are shown as their page shows them,
as far as the source says: no "#| …" option lines and no lines ending in
"#hide"; no code where `echo: false` (the cell's, the page's `execute:`, or
the project's); nothing for `include: false`; a listing's caption above its
code. What a cell draws exists only once its page is rendered, so the map
can't show it: a figure becomes a line, "Figure 3.2 (in the notes): its
caption" (its `fig-alt` if it has no caption), linked to it. A Mermaid cell's
source goes along with such a line, and concept-map.js draws the diagram in
its place with the site's own copy of Mermaid.

Shortcodes Pandoc doesn't know are written out where a statement can show
them ({{< kbd Enter >}} as a key, {{< var … >}} as its value from
_variables.yml) and left out otherwise (a page break, a video), and an
image's address is made relative to the map's page.

A label="…" is for a title too long for the map, or an item without a title:
  ::: {#prp-ring-basics label="Arithmetic in a ring"}
It may contain math ($…$), as titles may.

Options, all optional: {{< concept-map layout="book" examples="false" theorem-size="1.4" >}}
  layout          what a reader sees first: clusters, depth, book or free [clusters]
  outline         chapter outlines ("Show chapters") at first [true]
  examples        examples shown at first [true]
  exercises       exercises shown at first [true]
  definition-size, theorem-size, proposition-size, lemma-size, corollary-size,
  conjecture-size, example-size, exercise-size
                  a factor on that kind's usual size (which grows with how many
                  items use it): theorem-size="1.4" makes theorems 40% bigger [1]
  edge-width      the arrows' width, in pixels (lit: 1.7 times it) [1.3]
  drag-heat       how much dragging a node stirs the rest of the map, from 0
                  (only it, and what it bumps into, moves) to 1 [0.3]
  settle-time     seconds the map takes to come to rest once a dragged node is
                  let go (it then glides to a stop) [3]
The reader's own choices (layout, outlines, examples, exercises) are then
remembered in their browser.

The page also gets the same information as a list (headings by chapter; for
each item its title, what it uses, what uses it, and its statement), as plain
HTML: the map's List view, what a screen reader reads, and what's there
without JavaScript.

Statements are shown as written, with their references resolved here, since
Quarto never sees them: a reference to another item becomes a chip on the
card (a link in the list); one to a chapter or section becomes a link with
its title; a citation ([@DF2004, Prop. 1.1]) becomes "Dummit & Foote,
Prop. 1.1", linked to the references page, from the project's bibliography.
Links are relative to the map's page, wherever it sits in the project.
{{< include … >}} lines in chapters are expanded, so included items count.

The data is collected when the map's page renders. `quarto preview` re-renders
only the page you edit, so render the whole book to update the map.
]]

local KINDS = {
  def = "Definition", thm = "Theorem", prp = "Proposition", lem = "Lemma",
  cor = "Corollary", exm = "Example", cnj = "Conjecture", exr = "Exercise",
}

-- What Quarto numbers besides the items and equations, by its label's prefix.
local FLOATS = { fig = "Figure", tbl = "Table", lst = "Listing" }

-- A link's target that stands for "the item this is in", until the item is known.
local SELF = "#cm-self"

local function esc(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

-- Blocks for the instructor only, which must never reach the map: solutions,
-- and anything shown or hidden by profile.
local function instructor_only(el)
  return el.classes:includes("solution") or el.attributes["when-profile"] ~= nil
    or el.attributes["unless-profile"] ~= nil
end

-- Whether a block or span is shown on a web page, by format: nil if it says
-- nothing about format, else true or false (Quarto's own matching, so "pdf"
-- and "latex" are one, and "html" covers html4 and html5).
local function shown_on_the_web(el)
  local visible, hidden = el.classes:includes("content-visible"), el.classes:includes("content-hidden")
  local when, unless = el.attributes["when-format"], el.attributes["unless-format"]
  if not (visible or hidden) or not (when or unless) then return nil end
  local function matches(list)
    for f in list:gmatch("[^,%s]+") do if quarto.doc.is_format(f) then return true end end
    return false
  end
  local condition = (not when or matches(when)) and (not unless or not matches(unless))
  if visible then return condition else return not condition end
end

local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local text = f:read("a")
  f:close()
  return text
end

-- {{< include path >}} lines replaced by the file's text (a path starting
-- with / is from the project root; otherwise from the including file's folder).
local function expand_includes(text, root, dir, depth)
  if (depth or 0) > 5 then return text end
  return (text:gsub("{{<%s*include%s+([^%s>]+)%s*>}}", function(path)
    local full = path:sub(1, 1) == "/" and pandoc.path.join({ root, path:sub(2) })
      or pandoc.path.join({ root, dir, path })
    local inner = read_file(full)
    if not inner then return "" end
    return expand_includes(inner, root, pandoc.path.directory(pandoc.path.make_relative(full, root)), (depth or 0) + 1)
  end))
end

-- Code cells as plain code blocks, marked as cells (.cm-cell): ```{sage} (with
-- or without options) isn't Pandoc's own syntax, Quarto turns it into a cell
-- before Pandoc reads the file, and read as it stands it can swallow what
-- follows it (a "#| …" or "# comment" line is a heading to Pandoc), items and all.
local function plain_code_cells(text)
  return (("\n" .. text):gsub("(\n[ \t]*```+)[ \t]*{(%a[%w_%-]*)[^}\n]*}([ \t]*\n)", "%1{.%2 .cm-cell}%3"):sub(2))
end

-- Markdown, a caption say, as inlines (nil if it has none).
local function markdown_inlines(text)
  local first = pandoc.read(text, "markdown").blocks[1]
  return first and first.content and #first.content > 0 and first.content or nil
end

-- A cell option's value as inlines (nil if it has none); as a list of them
-- (fig-cap is one caption or a list of captions); as a string.
local function option_inlines(value)
  local ty = pandoc.utils.type(value)
  if ty == "Inlines" then return #value > 0 and value or nil end
  if ty == "Blocks" then return value[1] and value[1].content or nil end
  if ty == "string" then return markdown_inlines(value) end
  return nil
end
local function option_list(value)
  local out = {}
  if pandoc.utils.type(value) == "List" then
    for _, item in ipairs(value) do out[#out + 1] = option_inlines(item) end
  else
    out[1] = option_inlines(value)
  end
  return out
end
local function option_string(value)
  if value == nil or type(value) == "boolean" then return nil end
  local text = pandoc.utils.stringify(value)
  return text ~= "" and text or nil
end

-- A cell's options and its code. The options are its leading "#| key: value"
-- lines ("%%|" in a Mermaid cell, "//|" in an OJS one), read as YAML, as Quarto
-- reads them; the code is the rest, without the lines ending in "#hide"
-- (hide-lines.lua) and without blank lines at either end.
local function cell_parts(text)
  local yaml, code, leading = {}, {}, true
  for line in (text .. "\n"):gmatch("([^\n]*)\n") do
    local option = leading and (line:match("^%s*#|%s?(.*)$") or line:match("^%s*%%%%|%s?(.*)$")
      or line:match("^%s*//|%s?(.*)$"))
    if option then
      yaml[#yaml + 1] = option
    elseif not (leading and line:match("^%s*$")) then
      leading = false
      if not line:match("#hide%s*$") then code[#code + 1] = line end
    end
  end
  while #code > 0 and code[#code]:match("^%s*$") do code[#code] = nil end
  local options = {}
  if #yaml > 0 then
    local ok, meta = pcall(function()
      return pandoc.read("---\n" .. table.concat(yaml, "\n") .. "\n---\n", "markdown").meta
    end)
    if ok and meta and next(meta) ~= nil then
      options = meta
    else                                    -- not YAML (a colon in a caption without quotes, say): line by line
      for _, line in ipairs(yaml) do
        local key, value = line:match("^([%w_%-]+):%s*(.-)%s*$")
        if key and value == "false" then options[key] = false
        elseif key and value == "true" then options[key] = true
        elseif key and value ~= "" then options[key] = markdown_inlines(value) end
      end
    end
  end
  return options, table.concat(code, "\n")
end

-- Quarto's shortcodes, which Pandoc doesn't know. Outside code blocks, the
-- ones a statement can show are written out ({{< kbd Enter >}} as a key,
-- {{< var course.name >}} as its value in _variables.yml) and the rest are
-- left out (a page break, a video), rather than shown as "{{< … >}}".
-- {{{< … >}}}, Quarto's way of showing a shortcode itself, stays "{{< … >}}".
local function expand_shortcodes(text, variables)
  local function expand(name, rest)
    if name == "kbd" then
      local key = nil
      for token in rest:gmatch("%S+") do
        if not token:find("=", 1, true) then key = token; break end
        key = key or token:match("=(.*)$")
      end
      key = key and key:gsub('^"(.*)"$', "%1")
      return key and key ~= "" and ("<kbd>" .. esc(key) .. "</kbd>") or ""
    elseif name == "var" then
      local value = variables
      for part in rest:gmatch("[^%.%s]+") do
        value = type(value) == "table" and value[part] or nil
      end
      if value == nil or pandoc.utils.type(value) == "table" then return "" end
      if pandoc.utils.type(value) == "Inlines" then
        return (pandoc.write(pandoc.Pandoc({ pandoc.Plain(value) }), "markdown"):gsub("%s+$", ""))
      end
      return pandoc.utils.stringify(value)
    end
    return ""
  end
  local out, fence = {}, nil
  for line in (text .. "\n"):gmatch("([^\n]*)\n") do
    local f = line:match("^%s*(```+)") or line:match("^%s*(~~~+)")
    if fence then
      if f and f:sub(1, 1) == fence:sub(1, 1) and #f >= #fence and line:match("^%s*[`~]+%s*$") then fence = nil end
    elseif f then
      fence = f
    elseif line:find("{{<", 1, true) then
      line = line:gsub("{{{<(.-)>}}}", "\1%1\2")
        :gsub("{{<%s*([%w_%-]+)%s*(.-)%s*>}}", expand)
        :gsub("\1(.-)\2", "{{<%1>}}")
    end
    out[#out + 1] = line
  end
  return table.concat(out, "\n")
end

-- _variables.yml, for {{< var … >}}.
local function read_variables(root)
  local text = read_file(pandoc.path.join({ root, "_variables.yml" }))
  if not text then return {} end
  local ok, meta = pcall(function() return pandoc.read("---\n" .. text .. "\n---\n", "markdown").meta end)
  return ok and meta or {}
end

-- The text without its fenced code blocks (whose lines are code, not markdown).
local function outside_code(text)
  local out, fence = {}, nil
  for line in (text .. "\n"):gmatch("([^\n]*)\n") do
    local f = line:match("^%s*(```+)") or line:match("^%s*(~~~+)")
    if fence then
      if f and f:sub(1, 1) == fence:sub(1, 1) and #f >= #fence and line:match("^%s*[`~]+%s*$") then fence = nil end
    elseif f then
      fence = f
    else
      out[#out + 1] = line
    end
  end
  return table.concat(out, "\n")
end

-- The project's _quarto.yml: the chapter files of the book, in order (parts
-- flattened), each with the title of its part ("" outside any part), then the
-- appendices' (appendix = true), the bibliography files, and whether cells
-- show their code (`execute: echo:`; nil if it doesn't say).
local function project(root)
  local text = read_file(pandoc.path.join({ root, "_quarto.yml" }))
  if not text then return { chapters = {}, bibliography = {} } end
  local meta = pandoc.read("---\n" .. text .. "\n---\n", "markdown").meta
  local files = {}
  local function walk(list, part, appendix)
    if not list then return end
    for _, item in ipairs(list) do
      local ty = pandoc.utils.type(item)
      if ty == "Inlines" or ty == "string" then
        files[#files + 1] = { file = pandoc.utils.stringify(item), part = part, appendix = appendix }
      elseif ty == "table" then            -- a part: { part = …, chapters = … } (appendices: contents)
        walk(item.chapters or item.contents, item.part and pandoc.utils.stringify(item.part) or part, appendix)
      end
    end
  end
  if meta.book then
    walk(meta.book.chapters, "", false)
    walk(meta.book.appendices, "", true)
  end
  local bib = {}
  local b = meta.bibliography
  if b then
    if pandoc.utils.type(b) == "List" then
      for _, item in ipairs(b) do bib[#bib + 1] = pandoc.utils.stringify(item) end
    else
      bib[1] = pandoc.utils.stringify(b)
    end
  end
  local echo = nil
  if type(meta.execute) == "table" then echo = meta.execute.echo end
  return { chapters = files, bibliography = bib, echo = echo }
end

-- The bibliography's entries, as id -> "Dummit & Foote" (one author: "Lang";
-- three or more: "Artin et al."; no author: the title).
local function read_bibliography(root, files)
  local out = {}
  for _, file in ipairs(files) do
    local text = read_file(pandoc.path.join({ root, file }))
    local ok, doc = pcall(function()
      return text and pandoc.read(text, file:match("%.json$") and "csljson" or "bibtex")
    end)
    if ok and doc and doc.meta.references then
      for _, ref in ipairs(doc.meta.references) do
        local names = {}
        for _, a in ipairs(ref.author or ref.editor or {}) do
          names[#names + 1] = pandoc.utils.stringify(a.family or a.literal or a)
        end
        local who
        if #names == 0 then who = ref.title and pandoc.utils.stringify(ref.title) or pandoc.utils.stringify(ref.id)
        elseif #names == 1 then who = names[1]
        elseif #names == 2 then who = names[1] .. " & " .. names[2]
        else who = names[1] .. " et al." end
        out[pandoc.utils.stringify(ref.id)] = who
      end
    end
  end
  return out
end

local function blank(inlines)
  for _, il in ipairs(inlines) do
    if il.t ~= "Space" and il.t ~= "SoftBreak" and il.t ~= "LineBreak" then return false end
  end
  return true
end

-- Plain text for tooltips and screen readers; math stays TeX, between $…$.
local function plain(inlines)
  return pandoc.utils.stringify(pandoc.Inlines(inlines):walk({
    Math = function(m)
      return pandoc.Str(m.mathtype == "InlineMath" and ("$" .. m.text .. "$") or m.text)
    end,
  }))
end

-- prefix: for the ids the HTML gets (a footnote's, a code block's), which
-- must differ from one statement to the next on the same page
local function html(blocks, prefix)
  local out = pandoc.write(pandoc.Pandoc(blocks), "html", { html_math_method = "mathjax", identifier_prefix = prefix or "" })
  if prefix then out = out:gsub(' id="footnotes"', ' id="' .. prefix .. 'footnotes"') end
  out = out:gsub("<!%-%-.-%-%->", "")          -- an author's comments stay in the source (html-comments.lua)
  return (out:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- A theorem-like div's statement without its .uses line, and the ids listed there.
local function split_uses(blocks)
  local uses = {}
  local stripped = pandoc.Blocks(blocks):walk({
    Span = function(span)
      if span.classes:includes("uses") then
        span:walk({ Cite = function(cite)
          for _, c in ipairs(cite.citations) do uses[#uses + 1] = c.id end
        end })
        return {}
      end
    end,
  })
  local out = pandoc.Blocks({})
  for _, b in ipairs(stripped) do
    if not ((b.t == "Para" or b.t == "Plain") and blank(b.content)) then out:insert(b) end
  end
  -- the line break that followed the .uses line, if the statement continued the paragraph
  local first = out[1]
  if first and (first.t == "Para" or first.t == "Plain") then
    while first.content[1] and (first.content[1].t == "SoftBreak" or first.content[1].t == "Space") do
      first.content:remove(1)
    end
  end
  return out, uses
end

-- `root` is the project folder; `page` the map's page, relative to it (links
-- are made relative to the page's folder).
local function collect(root, page)
  local proj = project(root)
  local variables = read_variables(root)
  local page_dir = pandoc.path.split(pandoc.path.directory(page))
  local function from_page(path)
    -- relative to the page's folder: up out of it, then down to the file
    local target = pandoc.path.split(path)
    local common = 0
    while common < #page_dir and page_dir[common + 1] ~= "." and page_dir[common + 1] == target[common + 1] do
      common = common + 1
    end
    local parts = {}
    for i = common + 1, #page_dir do if page_dir[i] ~= "." then parts[#parts + 1] = ".." end end
    for i = common + 1, #target do parts[#parts + 1] = target[i] end
    return table.concat(parts, "/")
  end
  local function link_to(file, id)
    return from_page((file:gsub("%.qmd$", ".html"))) .. (id and id ~= "" and ("#" .. id) or "")
  end
  -- A file a chapter names (an image), as the map's page reaches it: the
  -- chapter writes it relative to its own folder, or from the project's with "/".
  local function resource(file, src)
    if src == "" or src:sub(1, 1) == "#" or src:match("^//") or src:match("^%a[%w+.%-]*:") then return src end
    local path = src:sub(1, 1) == "/" and src:sub(2) or (pandoc.path.directory(file) .. "/" .. src)
    local parts = {}
    for part in path:gmatch("[^/]+") do
      if part == ".." and #parts > 0 and parts[#parts] ~= ".." then parts[#parts] = nil
      elseif part ~= "." then parts[#parts + 1] = part end
    end
    return from_page(table.concat(parts, "/"))
  end

  local chapters, nodes, by_id = {}, {}, {}
  local off = {}                          -- id -> { name, url } of an item left off the map
  local headers = {}                      -- id -> { text = "Chapter 3" or the title, url = … }
  local refs_file = nil                   -- the chapter holding the bibliography (its {#refs} div)
  local number, appendices = 0, 0
  for _, entry in ipairs(proj.chapters) do
    local file = entry.file
    local text = read_file(pandoc.path.join({ root, file }))
    if text then
      text = plain_code_cells(expand_shortcodes(expand_includes(text, root, pandoc.path.directory(file)), variables))
      local doc = pandoc.read(text, "markdown")
      -- whether this page's cells show their code, unless a cell says otherwise
      local echo_default = proj.echo
      if type(doc.meta.execute) == "table" and doc.meta.execute.echo ~= nil then echo_default = doc.meta.execute.echo end
      if doc.meta.echo ~= nil then echo_default = doc.meta.echo end
      -- A check on the reading itself: every "::: {#id}" in the file should
      -- have come out as a div. If one didn't, something before it was read
      -- differently than Quarto reads it, and items are missing from the map.
      -- (One in a code block is code: a guide showing how to write an item.)
      local read_ids, unread = {}, {}
      doc.blocks:walk({ Div = function(div) if div.identifier ~= "" then read_ids[div.identifier] = true end end })
      for id in ("\n" .. outside_code(text)):gmatch("\n:::+[ \t]*{#([%w_%-]+)") do
        if not read_ids[id] then unread[#unread + 1] = id end
      end
      if #unread > 0 then
        quarto.log.warning("concept map: " .. file .. ": " .. #unread .. " item(s) couldn't be read and are missing from the map, starting at #"
          .. unread[1] .. " (look just before it for something unusual: an unclosed block, an odd code fence)")
      end
      doc.blocks = doc.blocks:walk({
        Div = function(div)
          if instructor_only(div) then return {} end
          local shown = shown_on_the_web(div)
          if shown == false then return {} elseif shown then return div.content end
        end,
        Span = function(span)
          if instructor_only(span) then return {} end
          local shown = shown_on_the_web(span)
          if shown == false then return {} elseif shown then return span.content end
        end,
      })
      local chapter = { file = file, part = entry.part, title = "", titleHtml = "", number = nil,
                        appendix = entry.appendix or nil }
      local h1 = nil
      for _, b in ipairs(doc.blocks) do
        if b.t == "Header" and b.level == 1 then h1 = b; break end
      end
      local title_inlines = h1 and h1.content or (doc.meta.title and pandoc.Inlines(doc.meta.title))
      if title_inlines then
        chapter.title = plain(title_inlines)
        chapter.titleHtml = html({ pandoc.Plain(title_inlines) })
      end
      if entry.appendix then
        -- an assignment: no chapter number; its exercises are named after its title
      elseif h1 and h1.classes:includes("chapter-zero") then
        chapter.number = 0                  -- see chapter-zero.lua
      elseif not (h1 and h1.classes:includes("unnumbered")) then
        number = number + 1
        chapter.number = number
      end
      if entry.appendix then appendices = appendices + 1 end
      -- Labelled display equations: Pandoc leaves "{#eq-…}" as text after the
      -- formula; it becomes the equation's number, and references to it work
      -- (see the top of this file). Appendices are lettered, as Quarto letters them.
      local equations = 0
      local prefix = entry.appendix and string.char(64 + appendices)
        or (chapter.number and tostring(chapter.number)) or nil
      doc.blocks = doc.blocks:walk({
        traverse = "topdown",
        Inlines = function(inlines)
          local i = 1
          while i <= #inlines do
            local m = inlines[i]
            if m.t == "Math" and m.mathtype == "DisplayMath" then
              local j = i + 1
              while inlines[j] and (inlines[j].t == "Space" or inlines[j].t == "SoftBreak") do j = j + 1 end
              local id = inlines[j] and inlines[j].t == "Str" and inlines[j].text:match("^{#(eq%-[%w_%-%.:]+)}$")
              if id then
                equations = equations + 1
                local n = prefix and (prefix .. "." .. equations) or tostring(equations)
                m.text = m.text .. " \\tag{" .. n .. "}"
                headers[id] = { text = "Equation " .. n, url = link_to(file, id) }
                for _ = i + 1, j do inlines:remove(i + 1) end
              end
            end
            i = i + 1
          end
          return inlines
        end,
      })
      -- Figures, tables and listings, numbered as Quarto numbers them (each
      -- kind in order, within the chapter), so that a reference to one reads
      -- "Figure 3.2"; and cells, as their page shows them (the top of this file).
      local counts = { fig = 0, tbl = 0, lst = 0 }
      -- "Figure 3.2" for the label of a figure, table or listing, which is then
      -- known to references; nil for anything else.
      local function numbered(id)
        local kind = id and id:match("^(%a+)%-")
        if not (kind and FLOATS[kind]) then return nil end
        counts[kind] = counts[kind] + 1
        local name = FLOATS[kind] .. " " .. (prefix and (prefix .. "." .. counts[kind]) or tostring(counts[kind]))
        headers[id] = { text = name, url = link_to(file, id) }
        return name
      end
      -- "Figure 3.2: its caption", as inlines (the name alone if there is no caption).
      local function captioned(name, text)
        local line = pandoc.Inlines({})
        if name then line:insert(pandoc.Str(name)) end
        if name and text and #text > 0 then line:insert(pandoc.Str(":")); line:insert(pandoc.Space()) end
        if text then line:extend(text) end
        return line
      end
      -- What only the rendered page has (a cell's figure, a diagram): a line
      -- naming it ("Figure 3.2", or "Figure" without a label), with a link to
      -- it in the notes (to the item it is in, without a label) and its
      -- caption or description, if it has one.
      local function in_notes(name, text, id)
        local line = pandoc.Inlines({
          pandoc.Strong({ pandoc.Str(name) }), pandoc.Space(), pandoc.Str("("),
          pandoc.Link({ pandoc.Str("in"), pandoc.Space(), pandoc.Str("the"), pandoc.Space(), pandoc.Str("notes") },
                      id and link_to(file, id) or SELF),
          pandoc.Str(")"),
        })
        if text and #text > 0 then line:insert(pandoc.Str(":")); line:insert(pandoc.Space()); line:extend(text) end
        return pandoc.Div({ pandoc.Para(line) }, pandoc.Attr("", { "cm-in-notes" }))
      end
      local function cell(block)
        local language = block.classes[1]
        local options, code = cell_parts(block.text)
        if options.include == false then return {} end
        local label = option_string(options.label)
        local kind = label and label:match("^(%a+)%-")
        local captions, descriptions = option_list(options["fig-cap"]), option_list(options["fig-alt"])
        local texts = #captions > 0 and captions or descriptions
        if language == "mermaid" or language == "dot" then
          -- A diagram, drawn in the reader's browser (Mermaid) or when the
          -- page is rendered (Graphviz). Mermaid's source goes along, for
          -- concept-map.js to draw in place of the line.
          local figure = kind == "fig" and label or nil
          local content = { in_notes(numbered(figure) or "Diagram", texts[1], figure) }
          local attributes = { { "data-diagram", language } }
          if descriptions[1] then attributes[2] = { "data-alt", plain(descriptions[1]) } end
          if language == "mermaid" and code:match("%S") then
            content[2] = pandoc.RawBlock("html", '<pre class="cm-diagram-source" hidden>' .. esc(code) .. "</pre>")
          end
          return pandoc.Div(content, pandoc.Attr("", { "cm-diagram" }, attributes))
        end
        local out = pandoc.Blocks({})
        local echo = options.echo
        if echo == nil then echo = echo_default end
        if echo ~= false and code:match("%S") then
          local listing = numbered(option_string(options["lst-label"]))
          local caption = option_inlines(options["lst-cap"])
          if listing or caption then
            out:insert(pandoc.Div({ pandoc.Para(captioned(listing, caption)) }, pandoc.Attr("", { "cm-caption" })))
          end
          -- (Sage is highlighted as Python, as Quarto highlights it)
          out:insert(pandoc.CodeBlock(code, pandoc.Attr("", { language == "sage" and "python" or language })))
        end
        if options.eval == false or options.output == false then return out end
        -- What it draws: a table, figures, or (code hidden, and nothing said) some output
        local hint = false
        for key in pairs(options) do
          if key:match("^fig%-") or key:match("^layout") then hint = true end
        end
        local table_caption = option_inlines(options["tbl-cap"])
        if kind == "tbl" or table_caption then
          local id = kind == "tbl" and label or nil
          out:insert(in_notes(numbered(id) or "Table", table_caption, id))
        elseif #texts > 1 then
          for i, text in ipairs(texts) do
            local id = kind == "fig" and (label .. "-" .. i) or nil
            out:insert(in_notes(numbered(id) or "Figure", text, id))
          end
        elseif kind == "fig" or texts[1] or hint then
          local id = kind == "fig" and label or nil
          local several = not texts[1] and (options["layout-ncol"] or options["layout-nrow"] or options.layout)
          out:insert(in_notes(numbered(id) or (several and "Figures" or "Figure"), texts[1], id))
        elseif echo == false then
          -- hidden code that draws (Sage, matplotlib) made a figure; anything else, some output
          local draws = code:match("plot") or code:match("Graphics") or code:match("%f[%w]line%(")
            or code:match("%f[%w]polygon%(") or code:match("%f[%w]circle%(") or code:match("%f[%w]arrow%(")
          out:insert(in_notes(draws and "Figure" or "Output", nil, nil))
        end
        return out
      end
      doc.blocks = doc.blocks:walk({
        traverse = "topdown",
        CodeBlock = function(block)
          if block.classes:includes("cm-cell") then return cell(block), false end
          -- a listing that isn't a cell: ```{#lst-x .python lst-cap="…"}
          local caption = block.attributes["lst-cap"]
          local name = numbered(block.identifier)
          if name or caption then
            block.attributes["lst-cap"] = nil
            return pandoc.Blocks({
              pandoc.Div({ pandoc.Para(captioned(name, caption and markdown_inlines(caption))) }, pandoc.Attr("", { "cm-caption" })),
              block,
            }), false
          end
        end,
        Div = function(div)                 -- ::: {#fig-x} … its caption, last :::
          local name = numbered(div.identifier)
          local last = div.content[#div.content]
          if name and last and last.t == "Para" then
            last.content = captioned(name, last.content)
            return div
          end
        end,
        Figure = function(figure)           -- ![its caption](file){#fig-x}, alone in its paragraph
          local name = numbered(figure.identifier)
          if name then
            local first = figure.caption.long[1]
            if first and first.content then first.content = captioned(name, first.content)
            else figure.caption.long = pandoc.Blocks({ pandoc.Plain(captioned(name)) }) end
            return figure
          end
        end,
        Image = function(image)
          image.src = resource(file, image.src)
          return image
        end,
        Table = function(tbl)               -- : its caption {#tbl-x}
          local last = tbl.caption.long[#tbl.caption.long]
          local inlines = last and last.content
          local tail = inlines and inlines[#inlines]
          local id = tail and tail.t == "Str" and tail.text:match("^{#(tbl%-[%w_%-%.:]+)}$")
          if id then
            inlines:remove(#inlines)
            while inlines[#inlines] and inlines[#inlines].t == "Space" do inlines:remove(#inlines) end
            last.content = captioned(numbered(id), inlines)
            return tbl
          end
        end,
      })
      doc.blocks:walk({
        Header = function(h)
          if h.identifier == "" then return nil end
          local text = (h.level == 1 and chapter.number) and ("Chapter " .. chapter.number) or plain(h.content)
          if h.level == 1 and entry.appendix then text = chapter.title end
          headers[h.identifier] = { text = text, url = link_to(file, h.level == 1 and "" or h.identifier) }
        end,
        Div = function(div)
          if div.identifier == "refs" then refs_file = file end
        end,
      })
      local counters, found = {}, 0
      doc.blocks:walk({
        Div = function(div)
          local prefix = div.identifier:match("^(%a+)%-")
          if not (prefix and KINDS[prefix]) then return nil end
          if entry.appendix and prefix ~= "exr" then return nil end   -- appendices: only exercises
          local blocks = pandoc.Blocks(div.content)
          local title_inlines = nil
          if blocks[1] and blocks[1].t == "Header" then
            title_inlines = blocks[1].content
            blocks:remove(1)
          end
          local statement, uses = split_uses(blocks)
          local here = link_to(file, div.identifier)       -- "in the notes", for what has no place of its own
          statement = statement:walk({ Link = function(link)
            if link.target == SELF then link.target = here; return link end
          end })
          counters[prefix] = (counters[prefix] or 0) + 1   -- counted even if left off, as Quarto counts
          local num = chapter.number and (chapter.number .. "." .. counters[prefix]) or nil
          local name = KINDS[prefix] .. (num and (" " .. num) or "")
          if entry.appendix then                           -- "Homework 3, Exercise 2"
            name = (chapter.title ~= "" and (chapter.title .. ", ") or "") .. KINDS[prefix] .. " " .. counters[prefix]
          end
          if div.classes:includes("no-map") then
            off[div.identifier] = { name = name, url = link_to(file, div.identifier) }
            return nil
          end
          local label_inlines = title_inlines
          if div.attributes.label and div.attributes.label ~= "" then
            local parsed = pandoc.read(div.attributes.label, "markdown").blocks[1]
            if parsed and parsed.content then label_inlines = parsed.content end
          end
          local node = {
            id = div.identifier,
            kind = prefix,
            name = name,                                   -- "Proposition 1.2"
            title = title_inlines and plain(title_inlines) or "",
            titleHtml = title_inlines and html({ pandoc.Plain(title_inlines) }) or "",
            label = label_inlines and plain(label_inlines) or name,
            -- (links dropped: labels sit in a layer hidden from screen readers, where a link would be a focus stop no one can hear)
            labelHtml = label_inlines and html({ pandoc.Plain(pandoc.Inlines(label_inlines):walk({ Link = function(l) return l.content end })) }) or name,
            titleInlines = title_inlines,                  -- title and label again below, with their citations resolved
            labelInlines = label_inlines,
            statement = statement,                         -- rendered below, once every id is known
            chapter = chapter,                             -- the table for now; its index below
            url = link_to(file, div.identifier),
            uses = uses,
          }
          nodes[#nodes + 1] = node
          by_id[node.id] = node
          found = found + 1
        end,
      })
      if found > 0 then chapters[#chapters + 1] = chapter end
    end
  end

  -- Arrows: dependency -> the item that uses it. Quarto warns about
  -- references that don't exist when it renders their chapter; the map says
  -- which arrows it had to leave out.
  local edges, unknown = {}, {}
  for _, node in ipairs(nodes) do
    for _, dep in ipairs(node.uses) do
      if by_id[dep] and dep ~= node.id then
        edges[#edges + 1] = { source = dep, target = node.id }
      elseif not by_id[dep] and not off[dep] then
        unknown[#unknown + 1] = node.id .. " uses " .. dep
      end
    end
    node.uses = nil
  end
  if #unknown > 0 then
    quarto.log.warning("concept map: no definition, theorem, example or exercise with these ids: "
      .. table.concat(unknown, "; "))
  end

  -- Exercises only when connected (see the top of this file); then chapters
  -- left with nothing go too, and the rest are numbered in order.
  local linked = {}
  for _, e in ipairs(edges) do linked[e.source] = true; linked[e.target] = true end
  local kept = {}
  for _, node in ipairs(nodes) do
    if node.kind == "exr" and not linked[node.id] then off[node.id] = node; by_id[node.id] = nil
    else kept[#kept + 1] = node end
  end
  nodes = kept
  local used, index = {}, {}
  for _, node in ipairs(nodes) do used[node.chapter] = true end
  local kept_chapters = {}
  for _, ch in ipairs(chapters) do
    if used[ch] then kept_chapters[#kept_chapters + 1] = ch; index[ch] = #kept_chapters end
  end
  chapters = kept_chapters
  for _, node in ipairs(nodes) do
    node.open = node.chapter.appendix and node.chapter.title ~= "" and node.chapter.title or nil
    node.chapter = index[node.chapter]
  end
  for _, ch in ipairs(chapters) do ch.appendix = nil end

  -- Statements, with their references resolved (see the top of this file).
  local bib = read_bibliography(root, proj.bibliography)
  local function resolve(cite)
    local all_nodes = true
    for _, c in ipairs(cite.citations) do if not by_id[c.id] then all_nodes = false end end
    if all_nodes then return nil end                -- chips, made by concept-map.js
    local out = pandoc.Inlines({})
    local in_text = cite.citations[1].mode == "AuthorInText"
    if not in_text then out:insert(pandoc.Str("[")) end
    for i, c in ipairs(cite.citations) do
      if i > 1 then out:insert(pandoc.Str(";")); out:insert(pandoc.Space()) end
      if #c.prefix > 0 then out:extend(c.prefix); out:insert(pandoc.Space()) end
      local h, who = headers[c.id], bib[c.id]
      local item = off[c.id] or by_id[c.id]
      if item then                                  -- an item (in a list with other things), or an exercise not on the map
        out:insert(pandoc.Link(pandoc.Inlines({ pandoc.Str(item.name) }), item.url))
      elseif h then
        out:insert(pandoc.Link(pandoc.Inlines({ pandoc.Str(h.text) }), h.url))
      elseif who then
        local label = pandoc.Inlines({ pandoc.Str(who) })
        out:insert(refs_file and pandoc.Link(label, link_to(refs_file, "ref-" .. c.id)) or pandoc.Span(label))
      else
        out:insert(pandoc.Str(c.id))
      end
      if #c.suffix > 0 then out:extend(c.suffix) end
    end
    if not in_text then out:insert(pandoc.Str("]")) end
    return out
  end
  local function no_links(inlines)
    return pandoc.Inlines(inlines):walk({ Link = function(l) return l.content end })
  end
  for _, node in ipairs(nodes) do
    node.statementHtml = html(pandoc.Blocks(node.statement):walk({ Cite = resolve }), "cm-" .. node.id .. "-")
    node.statement = nil
    -- A title or label citing a source reads "Lemma 3.1, Diaconis 1988", not "@diaconis1988" (labels: links dropped, as above)
    if node.titleInlines then
      local t = pandoc.Inlines(node.titleInlines):walk({ Cite = resolve })
      node.title, node.titleHtml = plain(t), html({ pandoc.Plain(t) })
    end
    if node.labelInlines then
      local l = no_links(pandoc.Inlines(node.labelInlines):walk({ Cite = resolve }))
      node.label, node.labelHtml = plain(l), html({ pandoc.Plain(l) })
    end
    node.titleInlines, node.labelInlines = nil, nil
  end

  -- The map assumes no circular dependencies: report any.
  local state, cycle = {}, nil
  local deps = {}
  for _, e in ipairs(edges) do
    deps[e.target] = deps[e.target] or {}
    table.insert(deps[e.target], e.source)
  end
  local function visit(id, path)
    if cycle then return end
    if state[id] == "done" then return end
    if state[id] == "open" then
      local loop, start = {}, false
      for _, p in ipairs(path) do
        if p == id then start = true end
        if start then loop[#loop + 1] = p end
      end
      loop[#loop + 1] = id
      cycle = loop
      return
    end
    state[id] = "open"
    path[#path + 1] = id
    for _, d in ipairs(deps[id] or {}) do visit(d, path) end
    path[#path] = nil
    state[id] = "done"
  end
  for _, node in ipairs(nodes) do visit(node.id, {}) end
  if cycle then
    quarto.log.warning("concept map: circular dependency " .. table.concat(cycle, " -> "))
  end

  return { chapters = chapters, nodes = nodes, edges = edges }
end

-- The map as a list, in HTML.
local function list_html(data)
  local by_id, deps, users = {}, {}, {}
  for _, n in ipairs(data.nodes) do by_id[n.id], deps[n.id], users[n.id] = n, {}, {} end
  for _, e in ipairs(data.edges) do
    table.insert(deps[e.target], e.source)
    table.insert(users[e.source], e.target)
  end
  local function relation(label, ids)
    if #ids == 0 then return "" end
    local links = {}
    for _, id in ipairs(ids) do
      links[#links + 1] = '<a href="#cm-item-' .. id .. '">' .. esc(by_id[id].name) .. "</a>"
    end
    return '<p class="cm-list-rel"><span class="cm-list-rel-label">' .. label .. "</span> "
      .. table.concat(links, ", ") .. "</p>"
  end
  local out = { '<div class="cm-list" id="concept-map-list">' }
  for c, ch in ipairs(data.chapters) do
    out[#out + 1] = '<section class="cm-list-chapter"><h2 class="cm-list-heading">'
      .. (ch.number and (ch.number .. " ") or "") .. ch.titleHtml .. "</h2>"
    out[#out + 1] = '<ul class="cm-list-items">'
    for _, n in ipairs(data.nodes) do
      if n.chapter == c then
        out[#out + 1] = table.concat({
          '<li class="cm-list-item cm-list-' .. n.kind .. '" id="cm-item-' .. n.id .. '" data-id="' .. n.id .. '">',
          '<p class="cm-list-name"><a href="' .. esc(n.url) .. '">' .. esc(n.name) .. "</a>"
            .. (n.titleHtml ~= "" and (": " .. n.titleHtml) or "") .. "</p>",
          relation("Uses", deps[n.id]),
          relation("Used by", users[n.id]),
          -- its math is typeset when it's opened (concept-map.js), not with the page: a book has thousands of formulas
          '<details><summary>Statement</summary><div class="cm-list-statement mathjax_ignore tex2jax_ignore">'
            .. n.statementHtml .. "</div></details>",
          "</li>",
        })
      end
    end
    out[#out + 1] = "</ul></section>"
  end
  out[#out + 1] = "</div>"
  return table.concat(out, "\n")
end


-- The viewer's motion options (graph-view.js reads them from the map's root):
-- data-drag-heat (0 to 1) and data-settle-time (seconds, more than 0).
local function motion_attrs(opt, name, esc)
  local out = ""
  for _, o in ipairs({ { "drag-heat", function(x) return x >= 0 and x <= 1 end, "a number from 0 to 1" },
                       { "settle-time", function(x) return x > 0 end, "a number of seconds, more than 0" } }) do
    local v = opt(o[1], "")
    if v ~= "" then
      local x = tonumber(v)
      if x and o[2](x) then out = out .. " data-" .. o[1] .. '="' .. esc(v) .. '"'
      else quarto.log.warning(name .. ": " .. o[1] .. '="' .. v .. "\" isn't " .. o[3] .. "; ignored") end
    end
  end
  return out
end

return {
  ["concept-map"] = function(args, kwargs, meta)
    if not quarto.doc.is_format("html") then return pandoc.Null() end
    local root = quarto.project.directory or pandoc.path.directory(quarto.doc.input_file)
    local page = pandoc.path.make_relative(quarto.doc.input_file, root)
    local data = collect(root, page)
    local options = {}
    for _, key in ipairs({ "layout", "outline", "examples", "exercises", "edge-width",
                           "definition-size", "theorem-size", "proposition-size", "lemma-size",
                           "corollary-size", "conjecture-size", "example-size", "exercise-size" }) do
      if kwargs[key] then
        local value = pandoc.utils.stringify(kwargs[key])
        if value ~= "" then options[key] = value end
      end
    end
    data.options = options
    -- the viewer (shared with any other map on the page), then the concept map's own part
    quarto.doc.add_html_dependency({
      name = "graph-view",
      version = "0.19.2",
      scripts = { "graph-view.js" },
      stylesheets = { "graph-view.css" },
    })
    quarto.doc.add_html_dependency({
      name = "concept-map",
      version = "0.19.2",
      scripts = { "concept-map.js" },
      stylesheets = { "concept-map.css" },
    })
    local json = pandoc.json.encode(data):gsub("</", "<\\/")
    return pandoc.RawBlock("html", table.concat({
      '<div class="graph-view concept-map" id="concept-map"'
        .. motion_attrs(function(key, default)
             local v = kwargs[key] and pandoc.utils.stringify(kwargs[key]) or ""
             return v ~= "" and v or default
           end, "concept map", esc) .. "></div>",
      list_html(data),
      '<script type="application/json" id="concept-map-data">' .. json .. "</script>",
      -- the map starts here, without waiting for the rest of the page and its scripts
      '<script>window.GraphView&&GraphView.start&&GraphView.start("concept-map")</script>',
    }, "\n"))
  end,
}
