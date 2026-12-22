--[[
single-heading.lua — the heading and the title of a document built on its own.

For a PDF built with the `single` profile (see single-refs.lua):

1. It puts the document's own heading back when Quarto has taken it away. In a
   document whose code cells run (Sage, Python), Quarto makes the first
   heading the document's title before any filter sees it: "# Homework 3
   {.centered-title}" arrives as "title: Homework 3", and without the heading
   and its class the exercises would be numbered 0.0.1, 0.0.2, … (In the book
   it stays a heading.)
2. It gives the PDF a title, which the book's PDF takes from the book and a
   tagged PDF must have (PDF/UA asks for dc:title): the document's first
   heading and the course's name, "Homework 3, Math 401", unless the document
   sets a title of its own. Nothing is printed: it is title-meta, not title.

It runs before the other filters (see _extension.yml): auto-numbering.lua and
centered-title.lua work on the heading, and turn it into LaTeX.
]]

if not quarto.doc.is_format("latex") then return {} end

local function single_profile()              -- as single-refs.lua finds it
  local listed = quarto.project and quarto.project.profile
  if type(listed) == "string" then listed = { listed } end
  local names = table.concat(type(listed) == "table" and listed or {}, ",") .. "," .. (os.getenv("QUARTO_PROFILE") or "")
  for p in names:gmatch("[^,%s]+") do
    if p == "single" then return true end
  end
  return false
end
if not single_profile() then return {} end

-- The document's first heading as its source has it, if the source gives the document no title.
local function source_heading()
  local f = io.open(quarto.doc.input_file, "r")
  if not f then return nil end
  local text = f:read("a")
  f:close()
  -- a code cell's opening line, ```{python}, isn't Pandoc's syntax: read it as a plain block
  text = ("\n" .. text):gsub("(\n[ \t]*```+)%s*{([%a][%w_]*)}", "%1 {.%2 .cell}"):sub(2)
  local doc = pandoc.read(text, "markdown")
  if doc.meta.title then return nil end
  for _, b in ipairs(doc.blocks) do
    if b.t == "Header" then return b.level == 1 and b or nil end
  end
  return nil
end

local function plain(x)
  return (pandoc.utils.stringify(x):gsub("%s+", " "))
end

function Pandoc(doc)
  if doc.meta.title then
    local heading = source_heading()
    if not (heading and plain(heading) == plain(doc.meta.title)) then return nil end   -- a title of its own
    doc.blocks:insert(1, heading)
    doc.meta.title = nil
  end
  if not doc.meta["title-meta"] then
    local heading = nil
    for _, b in ipairs(doc.blocks) do
      if b.t == "Header" and b.level == 1 then heading = plain(b); break end
    end
    local course = doc.meta.book and doc.meta.book.title and plain(doc.meta.book.title)
    local title = heading and course and (heading .. ", " .. course) or heading or course
    if title and title ~= "" then doc.meta["title-meta"] = title end
  end
  return doc
end
