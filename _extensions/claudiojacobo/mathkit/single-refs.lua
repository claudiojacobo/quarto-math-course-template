--[[
single-refs.lua — cross-references in a document built on its own.

A course is a book, and its PDF is the whole book. The `single` profile
(_quarto-single.yml: project type default) builds one document, a homework
or an exam or the syllabus, as its own PDF in a few seconds:

    quarto render homework/hw-3.qmd --to mathkit-pdf --profile single

Alone, the document can't resolve a reference to anything in another file:
"@thm-pythagoras" would print as "?@thm-pythagoras". This filter writes those
references itself, before Quarto sees them, with the number the item has in
the book's PDF: "Theorem 2.5", linked to the item on the course's website when
the book has a site-url.

Numbers are counted from the other files' sources, as Quarto and LaTeX count
them in the book:
  • chapters are numbered in the book's order, skipping unnumbered ones
    (a {.chapter-zero} chapter is 0: see chapter-zero.lua);
  • theorems, definitions, examples, remarks with an id, … each have their own count in a chapter
    ("Lemma 3.2"), as do figures, tables, listings and equations;
  • an exercise in a homework takes the number in the homework's title
    ("Homework 3" → Exercise 3.1), as auto-numbering.lua numbers it;
  • sections: a chapter is "Chapter 3", a second-level heading "Section 3.2"; a deeper
    heading, which has no number, is named for the section it is in.
Content for another format or another profile (.content-visible when-format=…,
when-profile=…) is left out before counting, as Quarto leaves it out.
A reference this can't number (an item in a document with no number of its
own, a figure in an appendix) is left for Quarto, which warns about it.

It also gives the PDF a title, which the book's PDF takes from the book and a
tagged PDF must have: the document's first heading and the course's name
("Homework 3, Math 401"), unless the document has a title of its own.

It runs at: pre-quarto (see _extension.yml), and only in a PDF built with the
`single` profile.
]]

if not quarto.doc.is_format("latex") then return {} end

local function active_profiles()
  local out = {}
  local listed = quarto.project and quarto.project.profile
  if type(listed) == "table" then
    for _, p in ipairs(listed) do out[tostring(p)] = true end
  elseif type(listed) == "string" then
    for p in listed:gmatch("[^,%s]+") do out[p] = true end
  end
  for p in (os.getenv("QUARTO_PROFILE") or ""):gmatch("[^,%s]+") do out[p] = true end
  return out
end
local PROFILES = active_profiles()
if not PROFILES.single then return {} end

local NBSP = "\u{00A0}"
local NAMES = {
  thm = "Theorem", lem = "Lemma", cor = "Corollary", prp = "Proposition",
  cnj = "Conjecture", def = "Definition", exm = "Example", exr = "Exercise",
  rem = "Remark", sol = "Solution", alg = "Algorithm",
  fig = "Figure", tbl = "Table", lst = "Listing", eq = "Equation",
}
local THEOREMS = { thm = true, lem = true, cor = true, prp = true, cnj = true, def = true, exm = true, exr = true,
                   rem = true, sol = true, alg = true }

local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local text = f:read("a")
  f:close()
  return text
end

-- {{< include path >}} lines replaced by the file's text (as in concept-map.lua).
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

-- A code cell's opening line, ```{python}, isn't Pandoc's syntax: read it as a plain block.
local function plain_code_cells(text)
  return (("\n" .. text):gsub("(\n[ \t]*```+)%s*{([%a][%w_]*)}", "%1 {.%2 .cell}"):sub(2))
end

-- The book: its files in order (appendix = true for the appendices'), and its site-url.
local function project(root)
  local out = { files = {}, site = nil }
  local seen = {}
  local function read(name, main)
    local text = read_file(pandoc.path.join({ root, name }))
    if not text then return end
    local meta = pandoc.read("---\n" .. text .. "\n---\n", "markdown").meta
    if not meta.book then return end
    local function walk(list, appendix)
      for _, item in ipairs(list or {}) do
        local ty = pandoc.utils.type(item)
        if ty == "Inlines" or ty == "string" then
          local file = pandoc.utils.stringify(item)
          if not seen[file] then
            seen[file] = true
            out.files[#out.files + 1] = { file = file, appendix = appendix }
          end
        elseif ty == "table" then            -- a part: { part = …, chapters = … } (appendices: contents)
          walk(item.chapters or item.contents, appendix)
        end
      end
    end
    walk(meta.book.chapters, not main)       -- a profile's extra documents are not numbered chapters
    walk(meta.book.appendices, true)
    if main and meta.book["site-url"] then
      out.site = pandoc.utils.stringify(meta.book["site-url"]):gsub("/+$", "")
    end
  end
  read("_quarto.yml", true)
  for profile in pairs(PROFILES) do
    if profile ~= "single" then read("_quarto-" .. profile .. ".yml", false) end
  end
  return out
end

-- Is this div or span left out of this build? (.content-visible / .content-hidden, by format and by profile)
local function left_out(el)
  local visible, hidden = el.classes:includes("content-visible"), el.classes:includes("content-hidden")
  if not (visible or hidden) then return false end
  local matches = true
  local a = el.attributes
  if a["when-format"] and not quarto.doc.is_format(a["when-format"]) then matches = false end
  if a["unless-format"] and quarto.doc.is_format(a["unless-format"]) then matches = false end
  if a["when-profile"] and not PROFILES[a["when-profile"]] then matches = false end
  if a["unless-profile"] and PROFILES[a["unless-profile"]] then matches = false end
  if visible then return not matches end
  return matches
end

-- A theorem, a remark, a proof, a solution or a block: a heading inside is its title.
local function titled_div(div)
  local kind = div.identifier:match("^(%a+)%-")
  if kind and THEOREMS[kind] then return true end
  for _, class in ipairs(div.classes) do
    if class == "remark" or class == "proof" or class == "solution" or class:match("^block%-") then return true end
  end
  return false
end

-- The number or letter in a document's title, as auto-numbering.lua finds it.
local function document_id(h1)
  if not (h1 and h1.classes:includes("centered-title")) then return nil end
  local text = pandoc.utils.stringify(h1)
  if text:find("Homework") then return text:match("Homework%s+(%w+)") end
  if h1.classes:includes("unnumbered") then return nil end
  local words = {}
  for word in text:gmatch("%S+") do words[#words + 1] = word end
  for i = 2, #words do
    local word = words[i]
    if i == #words or word:sub(-1) == ":" then
      local w = word:gsub("[%.:]+$", "")
      if w:match("^%d+$") or w:match("^%u$") then return w end
    end
  end
  return nil
end

-- id -> { kind = "thm", number = "2.5", file = "notes/x.qmd" }, for every file but `page`.
local function index(root, page)
  local proj = project(root)
  local items = {}
  local chapter = 0
  for _, entry in ipairs(proj.files) do
    local file = entry.file
    local text = read_file(pandoc.path.join({ root, file }))
    if text then
      text = plain_code_cells(expand_includes(text, root, pandoc.path.directory(file)))
      local doc = pandoc.read(text, "markdown")
      doc.blocks = doc.blocks:walk({
        Div = function(div)
          if left_out(div) then return {} end
          if titled_div(div) then              -- its heading is its title, not a section
            div.content = div.content:filter(function(b) return b.t ~= "Header" end)
            return div
          end
        end,
        Span = function(span) if left_out(span) then return {} end end,
      })
      local h1 = nil
      for _, b in ipairs(doc.blocks) do
        if b.t == "Header" and b.level == 1 then h1 = b; break end
      end
      -- what its items are numbered with: a chapter's number, or a document's own
      local prefix, numbered_chapter = nil, false
      if not entry.appendix then
        if h1 and h1.classes:includes("chapter-zero") then
          prefix, numbered_chapter = "0", true
        elseif not (h1 and h1.classes:includes("unnumbered")) then
          chapter = chapter + 1
          prefix, numbered_chapter = tostring(chapter), true
        end
      end
      local titled = document_id(h1)          -- exercises and listings only (auto-numbering.lua)
      if file ~= page then
        local counters, sections = {}, 0
        local function add(id, kind)
          if not id or id == "" then return end
          local with = prefix
          if titled and (kind == "exr" or kind == "lst") then with = titled end
          if not with then return end
          counters[kind] = (counters[kind] or 0) + 1
          -- (an id used twice keeps its first number, where a link to it lands)
          if not items[id] then items[id] = { kind = kind, number = with .. "." .. counters[kind], file = file } end
        end
        if numbered_chapter and h1 and h1.identifier ~= "" then
          items[h1.identifier] = { kind = "chapter", number = prefix, file = file }
        end
        doc.blocks:walk({
          traverse = "topdown",
          Header = function(h)
            if numbered_chapter and h.level == 2 and not h.classes:includes("unnumbered") then
              sections = sections + 1
              if h.identifier ~= "" then
                items[h.identifier] = { kind = "section", number = prefix .. "." .. sections, file = file }
              end
            elseif numbered_chapter and h.level > 2 and h.identifier ~= "" then
              -- a deeper heading has no number of its own: the section it is in, linked to the heading
              items[h.identifier] = { kind = "section", file = file,
                                      number = sections > 0 and (prefix .. "." .. sections) or prefix }
            end
          end,
          Div = function(div)
            local kind = div.identifier:match("^(%a+)%-")
            if kind and (THEOREMS[kind] or kind == "fig" or kind == "tbl" or kind == "lst") then
              add(div.identifier, kind)
              if not THEOREMS[kind] then return div, false end   -- a figure's own image is not another figure
            end
          end,
          Figure = function(figure)
            if figure.identifier:match("^fig%-") then add(figure.identifier, "fig"); return figure, false end
          end,
          Image = function(image)
            if image.identifier:match("^fig%-") then add(image.identifier, "fig") end
          end,
          Table = function(tbl)
            if tbl.identifier:match("^tbl%-") then add(tbl.identifier, "tbl") end
          end,
          CodeBlock = function(block)
            if block.identifier:match("^lst%-") then add(block.identifier, "lst") end
            if block.classes:includes("cell") then        -- a cell's #| label: fig-…, tbl-…, lst-label: lst-…
              for line in block.text:gmatch("[^\n]+") do
                local key, value = line:match("^%s*[#%%/]+|%s*([%w%-]+)%s*:%s*([%w_%-]+)")
                if not key then break end
                local kind = value:match("^(%a+)%-")
                if key == "label" and (kind == "fig" or kind == "tbl") then add(value, kind) end
                if key == "lst-label" and kind == "lst" then add(value, "lst") end
              end
            end
          end,
          Inlines = function(inlines)
            -- a labelled display equation: Pandoc leaves "{#eq-…}" as text after the formula
            for i, el in ipairs(inlines) do
              if el.t == "Math" and el.mathtype == "DisplayMath" then
                local j = i + 1
                while inlines[j] and (inlines[j].t == "Space" or inlines[j].t == "SoftBreak") do j = j + 1 end
                local id = inlines[j] and inlines[j].t == "Str" and inlines[j].text:match("^{#(eq%-[%w_%-]+)}")
                if id then add(id, "eq") end
              end
            end
          end,
        })
      end
    end
  end
  return items, proj.site
end

local root = quarto.project.directory or pandoc.path.directory(quarto.doc.input_file)
local page = pandoc.path.make_relative(quarto.doc.input_file, root)

local items, site = nil, nil
local own = {}                               -- the ids this document defines: Quarto's to resolve
local function lookup(id)
  if not id:match("^%a+%-") then return nil end
  if not items then items, site = index(root, page) end
  local key = id:sub(1, 1):lower() .. id:sub(2)   -- @Thm-… capitalizes the prefix
  if own[key] then return nil end
  return items[key], key
end

local function name_of(item, meta)
  local key = (item.kind == "chapter" and "ch" or item.kind == "section" and "sec" or item.kind) .. "-prefix"
  local custom = meta and meta.crossref and meta.crossref[key]
  if custom then return pandoc.utils.stringify(custom) end
  if item.kind == "chapter" then return "Chapter" end
  if item.kind == "section" then return "Section" end
  return NAMES[item.kind]
end

local doc_meta = nil

return {
  {
    Pandoc = function(doc)
      doc_meta = doc.meta
      -- The PDF's title (its properties, and what a tagged PDF must have: PDF/UA asks for dc:title).
      -- In the book it is the book's; a document on its own has only its first heading, so:
      -- "Homework 3, Math 401". Nothing is printed: this is title-meta, not title.
      if not doc.meta.title and not doc.meta["title-meta"] then
        local heading = nil
        for _, b in ipairs(doc.blocks) do
          if b.t == "Header" and b.level == 1 then heading = pandoc.utils.stringify(b); break end
        end
        local course = doc.meta.book and doc.meta.book.title and pandoc.utils.stringify(doc.meta.book.title)
        local title = heading and course and (heading .. ", " .. course) or heading or course
        if title and title ~= "" then
          doc.meta["title-meta"] = title
          return doc
        end
      end
    end,
    Div = function(el) if el.identifier ~= "" then own[el.identifier] = true end end,
    Header = function(el) if el.identifier ~= "" then own[el.identifier] = true end end,
    Figure = function(el) if el.identifier ~= "" then own[el.identifier] = true end end,
    Image = function(el) if el.identifier ~= "" then own[el.identifier] = true end end,
    Table = function(el) if el.identifier ~= "" then own[el.identifier] = true end end,
    CodeBlock = function(el)
      if el.identifier ~= "" then own[el.identifier] = true end
      for id in el.text:gmatch("|%s*[%w%-]*label%s*:%s*([%w_%-]+)") do own[id] = true end
    end,
    Str = function(el)
      local id = el.text:match("^{#(eq%-[%w_%-]+)}")
      if id then own[id] = true end
    end,
  },
  {
    Cite = function(cite)
      local any = false
      for _, c in ipairs(cite.citations) do
        if lookup(c.id) then any = true end
      end
      if not any then return nil end
      local out = pandoc.Inlines({})
      for i, c in ipairs(cite.citations) do
        if i > 1 then out:insert(pandoc.Str(",")); out:insert(pandoc.Space()) end
        local item, id = lookup(c.id)
        if item then
          local text = pandoc.Inlines({})
          if #c.prefix > 0 then
            text:extend(c.prefix); text:insert(pandoc.Str(NBSP))
          elseif c.mode ~= "SuppressAuthor" then
            text:insert(pandoc.Str(name_of(item, doc_meta) .. NBSP))
          end
          text:insert(pandoc.Str(item.number))
          if site then
            local anchor = (item.kind == "chapter") and "" or ("#" .. id)
            out:insert(pandoc.Link(text, site .. "/" .. item.file:gsub("%.qmd$", ".html") .. anchor))
          else
            out:extend(text)
          end
          out:extend(c.suffix)
        else
          out:insert(pandoc.Cite({ pandoc.Str("@" .. c.id) }, { c }))
        end
      end
      return out
    end,
  },
}
