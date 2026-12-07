-- This is file 'novelette-luasupport.lua', part of Novelette document class.

-- For Copyright and License, see accompanying file 'novelette.cls'.
-- File version: 2026-08-20.
-- Namespace: nvt prefix.

-- Instead of using elaborate LaTeX macros to parse settings, Novelette takes each setting,
-- then passes it to Lua. In the case of strings that may contain macro codes, the raw strings
-- may be expanded and/or detokenized before being sent to Lua. Here, the values
-- are sanity-checked. Bad values remain their defaults, if possible. Some values are calculated
-- in relation to other settings. The results are stored in Lua as variables, and passed back
-- to LaTeX as '\tmp...' numbers or strings. There, the '\tmp...' variables are converted to
-- LaTeX settings, typically '\def\nvt@..' form, or error/warning messages.
-- This strategy avoids complicated catcode changes.

-- In LaTeX, something such as 123.45 can be treated as a string or decimal number, because
-- LaTeX does not assign variable types. But Lua does assign variable types. Most (not all)
-- variables passed from LaTeX to Lua are received as strings, even if they look like a number.
-- Then Lua can change the variable type, and also fork depending on whether the change succeeds.

-- Without help, Lua only processes characters per-byte. That means that ASCII works well,
-- but UTF-8 needs help. Fortunately, there is a Lua unicode.utf8 library for that purpose.
-- The code relies on Lua 5.3+ for utf8 capabilities. It has been in luatex for many years.
if not (_VERSION >= 'Lua 5.3') then
  tex.sprint('\\makeatletter\\nvt@fatal{Your TeX installation is much too old. Cannot continue.}')
end
--

nvt = nvt or {} -- Namespace. NOT local !

-- Variables. These are the defaults. Quotes mean that the variable is a string, even if it looks
-- like a number. Without quotes, the variable is a number or a boolean.
nvt.inch = 72.27 -- Converts in to pt.
nvt.mm = 2.8452755876 -- Converts mm to pt.
nvt.classdir = '' -- Becomes absolute path to novelette.cls (the one actually used).
nvt.currentmode = 'draft' -- Default.
nvt.startmode = 'draft' -- Default.
nvt.subdocs = {} -- Holds path/filename for \subdoc call, to prevent cyclic error.
nvt.subdocs[1] = 'placeholder'
nvt.good = true -- Becomes false if error or warning. Once false, remains false.
nvt.title = 'Untitled Document'
nvt.author = 'Anonymous Author'
nvt.subtitle = '<not provided>'
nvt.docdate = '<not provided>'
nvt.now = nvt.now or '' -- Set in novelette.cls as nvt@now, then sent here. Format D:---
nvt.version = '<not provided>'
nvt.imageclass = false -- Becomes true when class option [image].
nvt.lang = 'en'
nvt.nohyphens = false -- Becomes true if lang requests no hyphenation.
nvt.pagestyle = 'marcen'
nvt.header = false
nvt.footer = true
nvt.lines = 35
nvt.errlist = {} -- Accumulates brief Novelette error messages.
nvt.warnlist = {} -- Accumulates brief Novelette warning messages.
nvt.misslist = '' -- List of missing characters, by Unicode.
nvt.nodialist = ''
nvt.ltxerr = 0 -- Counts non-Novelette errors.
nvt.ltxwarn = 0 -- Counts non-Novelette warnings. 
nvt.overfull = 0 -- Counts overfull hboxes.
nvt.underfull = 0 -- Counts underfull hboxes.
nvt.trimwidth = 5.5*nvt.inch -- Default finished book interior page width,
nvt.trimheight = 5.5*nvt.inch -- and height.
nvt.trimtext = 'width=5.5in,height=8.5in' -- Default string.
nvt.pagewidth = 5.5*nvt.inch -- Default PDFpage width, always same as trimwidth,
nvt.pageheight = 8.5*nvt.inch -- and height.
nvt.em = 12.05 -- Default font pt, usually changed by calculation.
nvt.bls = 14.46 -- Default baselineskip pt, usually changed by calculation.
nvt.linegap = 0 -- Calculated later. Normal text minimum gap from descender to next ascender.
nvt.charperline = 66 -- Estimated average characters (incl spaces) per line of text.
nvt.glue = 0.125*nvt.inch -- Width of glue strip, at spine.
nvt.moreglue = false -- If true, nvt.glue becomes larger.
nvt.minmargin = 0.5*nvt.inch -- This and following apply to default trimsize 5.5x8.5in.
nvt.evensidemargin = 0.5*nvt.inch
nvt.oddsidemargin = 0.625*nvt.inch
nvt.topmargin = 0.5*nvt.inch
nvt.textwidth = 3.875*nvt.inch
nvt.dopdfx = true
nvt.oi = 'fogra'
nvt.doexamine = false
nvt.examinemsg = 0
nvt.endpdf = 0 -- Becomes \endpdf setting.
nvt.nopageflip = false
nvt.qq = 0 -- Counts bad use of " (double quotes).
nvt.notdef = 0  -- Increments when .notdef glyph appears.
nvt.todo = 0 -- Increments when \todo used.
nvt.clsvar = '' -- For experimental document class option.
nvt.luaerr = false -- Becomes true if lua error.
nvt.metric = false -- Becomes true if trimsize uses mm units. Once true, remains true.
nvt.pagelist = '' -- Might become nonempty when nvt.doexamine==true.
nvt.thisissubdoc = false -- Becomes true when compiling only subdoc files.
nvt.preamble = true -- Becomes false AtBeginDocument.
nvt.didyada = false -- Becomes true if \yada used.
nvt.guide = 0 -- Becomes nonzero if guide enabled.
nvt.allfonts = 'main,dark,heavy,black,thick,thin,light,gero,plas,icel'
nvt.usefont = {}
nvt.usefont['main'] = true ; nvt.usefont['dark'] = false ; nvt.usefont['heavy'] = false
nvt.usefont['black'] = false ; nvt.usefont['thick'] = false
nvt.usefont['thin'] = false ; nvt.usefont['gero'] = false
nvt.usefont['plas'] = false ; nvt.usefont['light'] = false ; nvt.usefont['icel'] = false
nvt.space = {} -- em width of space character in font
nvt.space['main'] = 0.21 ; nvt.space['dark'] = 0.21 ; nvt.space['heavy'] = 0.24
nvt.space['black'] = 0.3 ; nvt.space['thick'] = 0.24
nvt.space['thin'] = 0.24 ; nvt.space['gero'] = 0.238
nvt.space['plas'] = 0.426 ; nvt.space['light'] = 0.21 ; nvt.space['icel'] = 0.26
nvt.headfont = 'main'
nvt.headscale = 0.93
nvt.headfeat = ''
nvt.headtrack = 2
nvt.headital = true
nvt.didstyle = {} -- true when its default style is set
nvt.styleleft = {} ; nvt.styleright = {} -- left and right fill
nvt.styletrack = {} -- tracking 0 - 9
nvt.stylefont = {} -- nvt@ font name
nvt.stylecn = {} -- short case name
nvt.stylespace = {} -- em width of space character, depends on font
nvt.stylescale = {} -- font scale
nvt.styleraw = {} -- OpenType raw features
for i = 0, 9 do
  nvt.didstyle[i] = false
  nvt.styleleft[i] = '\\hfill'
  nvt.styleright[i] = '\\hfill'
  nvt.styletrack[i] = '2'
  nvt.stylefont[i] = 'main'
  nvt.stylecn[i] = 'none'
  nvt.styleraw[i] = 'RawFeature={}'
  nvt.stylespace[i] = 0.21
  nvt.stylescale[i] = 1
end
nvt.stylescale[1]=2 ; nvt.stylescale[2]=1.4 ; nvt.stylescale[3]=1.2 ; nvt.stylescale[4]=1.1
nvt.didtitle = false
nvt.didauthor = false
nvt.didsubtitle = false
nvt.didversion = false
nvt.diddocdate = false
nvt.didmode = false
nvt.didtrimsize = false
nvt.didlayout = false
nvt.didheadstyle = false
nvt.didscenestyle = false
nvt.didfootnotestyle = false
nvt.sumbuffer = {} -- Will contain summary and other info.
nvt.entries = {} -- For toc: nvt.entries[i] = 'id,tocpage;bookpage'
nvt.badentrylist = '' -- Accumulates bad entry/actual info.
nvt.eid = ',' -- Accumulates comma-separated entry id.
nvt.cid = ',' -- Accumulates comma-separated component id.
nvt.tocbad = 0 -- Increments for bad toc entry or subentry.
local GLYPH = node.id('glyph')
local GLUE = node.id('glue')
local HLIST = node.id('hlist')
local VLIST = node.id('vlist')
local RULE = node.id('rule')
local KERN = node.id('kern')
local WHATSIT = node.id('whatsit')
--


-- Part of filter for removing "only floats" warning:
nvt.saysfloats = function (s)
  if string.find(s, 'only floats') then tex.sprint('\\def\\tmpsaysfloats{1}') end
end
--


-- Parse \sk:
nvt.sk = function (s)
  local n = tonumber(s) ; local k
  if n and n >= -10 and n <= 10 then
    k = n * 0.084
    tex.sprint('\\def\\tmpkern{' .. k .. '}') ; tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}')
  end
end
--


-- Instead of tlig ligatures:
nvt.addfontliga = function ()
  fonts.handlers.otf.addfeature{
    name = "nvtl", type = "ligature", features = everywhere,
    data = {
      [0x2A8F] = {0x0060, 0x0060, 0x0060}, [0x2A90] = {0x0027, 0x0027, 0x0027},
      [0x2013] = {0x002D, 0x002D}, [0x2014] = {0x002D, 0x002D, 0x002D},
      [0x201C] = {0x0060, 0x0060}, [0x201D] = {0x0027, 0x0027}, [0x00A1] = {0x0021, 0x0060},
      [0x00BF] = {0x003F, 0x0060}, [0x201E] = {0x002C, 0x002C},
      [0x00AB] = {0x003C, 0x003C}, [0x00BB] = {0x003E, 0x003E},
    },
    flags = noflags, prepend = true,
  }
end
--


-- Instead of tlig substitutions:
nvt.addfontsub = function ()
  fonts.handlers.otf.addfeature{
    name = "nvts", type = "substitution", features = everywhere,
    data = {
      [0x0022] = 0x00B8, [0x0027] = 0x2019, [0x0060] = 0x2018,
    },
    flags = noflags, prepend = true,
  }
end
--


-- Add error and warning messages to summary file:
nvt.adderr = function (s, e)
  if e and e ~= '' then
    table.insert(nvt.errlist, 'Overall: ' .. s)
  else
    table.insert(nvt.errlist, 'p. ' .. tex.getcount('c@page') .. ': ' .. s)
  end
end
nvt.addwarn = function (s, e)
  if e and e ~= '' then
    table.insert(nvt.warnlist, 'Overall: ' .. s)
  else
    table.insert(nvt.warnlist, 'p. ' .. tex.getcount('c@page') .. ': ' .. s)
  end
end
--


-- Parse \endpdf:
nvt.atendpdf = function (s)
  s = string.gsub(s, ' ', '') ; s = tonumber(s) ; if not s then s = 0 end
  if s == 0 or s == 1 or s == 2 or s == 3 or s == 4 then
    nvt.endpdf = s ; tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Generate \yada pseudo-lipsum dummy text:
nvt.dummytext = function (p)
  nvt.didyada = true
  if p == '' then p = 0 end ; p = tonumber(p) ; if not p then p = 4 end
  if p and p >= 0 and p <= 9 and nvt.startmode ~= 'preview' and nvt.startmode ~= 'final' then
    local bword = {'Ante', 'Amet', 'Cras', 'Diam', 'Eget', 'Elit', 'Erat', 'Nunc',
      'Orci', 'Quis', 'Augue', 'Dolor', 'Etiam', 'Felis', 'Justo', 'Lorem', 'Ipsum',
      'Magna', 'Nulla', 'Risus', 'Vitae', 'Auctor', 'Libero', 'Ligula', 'Luctus',
      'Primis', 'Rutrum', 'Sapien', 'Semper', 'Tellus', 'Turpis'}
    local sword = {'a', 'ab', 'ac', 'ad', 'at', 'et', 'eu', 'in', 'se', 'si', 'ut',
      'dis', 'est', 'hic', 'hoc', 'quo', 'nam', 'nec', 'non', 'sed', 'sin', 'sit', 'vel'}
    local mword = {'ante', 'amet', 'cras', 'diam', 'eget', 'elit', 'erat', 'nunc',
      'orci', 'quis', 'augue', 'dolor', 'etiam', 'felis', 'justo', 'lorem', 'ipsum',
      'magna', 'nulla', 'risus', 'vitae', 'auctor', 'libero', 'ligula', 'luctus',
      'primis', 'rutrum', 'sapien', 'semper', 'tellus', 'turpis'}
    local lword = {'aliquet', 'cubilia', 'egestas', 'gravida', 'iaculis', 'natoque',
      'posuere', 'pretium', 'quisque', 'solales', 'viverra', 'accumsan', 'admissum',
      'faucibus', 'legendus', 'litteras', 'maecenas', 'nascetur', 'profecto', 'pulvinar',
      'praesent', 'suscipit', 'ultrices'}
    local bstart = math.random(31)
    local bjump = math.random(30)
    local sstart = math.random(23)
    local sjump = math.random(22)
    local mstart = bstart + 1 ; if mstart > 31 then mstart = 1 end
    local mjump = math.random(30)
    local lstart = math.random(23)
    local ljump = math.random(22)
    if p == 0 then
      local sentence = {}
      table.insert(sentence, bword[bstart])
      table.insert(sentence, sword[sstart])
      table.insert(sentence, lword[lstart])
      local d = table.concat(sentence, ' ')
      d = string.gsub(d, ' $', '') ; d = d .. '.'
      tex.sprint('\\par{}' .. d .. '\\par{}')
    else
      local paragraph = {} ; local w = 0
      for n = 1, p do
        local sentence = {} ; local comma = math.random(2)
        local sentlen = math.random(4) + 5
        local bthis = math.mod(bstart + (w * bjump), 31) + 1
        table.insert(sentence, bword[bthis])
        for i = 1, sentlen - 1 do
          local sthis = math.mod(sstart + (w * sjump), 23) + 1
          local mthis = math.mod(mstart + (w * mjump), 31) + 1
          if mthis == bthis then
            if mthis < 23 then mthis = mthis + 1 else mthis = 1 end
          end 
          local lthis = math.mod(lstart + (w * ljump), 23) + 1
          if w == 0 or w == 3 or w == 6 then
            table.insert(sentence, sword[sthis])
          elseif w == 1 or w == 4 or w == 7 then
            table.insert(sentence, lword[lthis])
          else
            if comma == 2 and sentlen >= 5 then
              table.insert(sentence, mword[mthis] .. ',')
            else
              table.insert(sentence, mword[mthis])
            end
          end
          comma = 1 ; w = w + 1
        end
        local d = table.concat(sentence, ' ')
        d = string.gsub(d, ' $', '') ; d = d .. '.'
        table.insert(paragraph, d)
      end
      local d = table.concat(paragraph, ' ')
      d = string.gsub(d, ' $', '')
      tex.sprint('\\par{}' .. d .. '\\par{}')
    end
  end
end
--


-- Parse toc \entry option:
nvt.entry = function (s)
  local n, nn, l, ll, p, pp, a, idp ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  local gotp = false ; local gotid = false
  local lok = true ; local pok = true ; local idok = true
  s = string.gsub(s, ' ', '') ; s = s .. ','
  if string.find(s, 'lead=') then
    l, n = string.gsub(s, '.*lead=', '') ; l = string.gsub(l, ',.*', '')
    if n == 1 then
      ll = tonumber(l)
      if ll and ll == math.floor(ll) and ll >= 0 and ll <= 99 then
        s = string.gsub(s, 'lead=' .. l, '') ; tex.sprint('\\def\\tmplead{' .. l .. '}')
      else
        lok = false
      end
    else
      lok = false
    end
  end
  if lok == false then tex.sprint('\\def\\tmplead{{\\char"FFFD}}') end
  if string.find(s, 'page=') then
    gotp = true
    p, n = string.gsub(s, '.*page=', '') ; p = string.gsub(p, ',.*', '')
    if n == 1 then 
     pp = tonumber(p)
      a = string.gsub(p, 'x', '') ; a = string.gsub(a, 'v', '') ; a = string.gsub(a, 'i', '')
      if pp and pp == math.floor(p) and pp >= 0 and pp <= 999 then
        tex.sprint('\\def\\tmppage{' .. p .. '}') ; s = string.gsub(s, 'page=' .. p, '')
      elseif not pp and a == '' then
        tex.sprint('\\def\\tmppage{' .. p .. '}') ; s = string.gsub(s, 'page=' .. p, '')
      elseif nvt.startmode == 'draft' and pp == 0 then
        tex.sprint('\\def\\tmppage{0}') ; s = string.gsub(s, 'page=0', '')
      else
        pok = false
      end
    else
      pok = false
    end
    if pok == false then tex.sprint('\\def\\tmppage{{\\char"FFFD}}') end
  end
  if string.find(s, 'id=') then
    gotid = true
    id, n = string.gsub(s, '.*id=', '') ; id = string.gsub(id, ',.*', '')
    if n == 1 then
      a = string.gsub(id, '%a', '') ; a = string.gsub(a, '%d', '')
      if a == '' and string.len(id) <= 8 then
        if not string.find(nvt.eid, ',' .. id .. ',') then
          tex.sprint('\\def\\tmpid{' .. id .. '}') ; s = string.gsub(s, 'id=' .. id, '')
          nvt.eid = nvt.eid .. id .. ','
        else
          idok = false
        end
      else
        idok = false
      end
    else
      idok = false
    end
    if idok == false then tex.sprint('\\def\\tmpid{??}') end
  end
  s = string.gsub(s, ',', '')
  if uneven == true then
    tex.sprint('\\def\\tmpreturn{-2}')
    nvt.tocbad = nvt.tocbad + 1 ; table.insert(nvt.entries, '<bad entry in table>') 
  elseif (gotp == true and gotid == false) or (gotp == false and gotid == true) then
    table.insert(nvt.entries, '<bad entry in table>')
    nvt.tocbad = nvt.tocbad + 1 ; tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  elseif lok == false or pok == false or idok == false then
    table.insert(nvt.entries, '<bad entry in table>')
    nvt.tocbad = nvt.tocbad + 1 ; tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  elseif gotp == true and gotid == true then
    idp = id .. ',' .. p ; table.insert(nvt.entries, idp) ; tex.sprint('\\def\\tmpreturn{1}')
  elseif s == '' and lok == true and idok == true and pok == true then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    nvt.tocbad = nvt.tocbad + 1 ; tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
    table.insert(nvt.entries, '<bad entry in table>')
  end
end
--


-- Parse toc \subentry option:
nvt.subentry = function (s)
  local n, n ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  s = string.gsub(s, ' ', '') ; s = s .. ',' ; local n, t
  if string.find(s, 'size=') then
    t, n = string.gsub(s, '.*size=', '') ; t = string.gsub(t, ',.*', '')
    if n == 1 then
      if t == 'small' then
        tex.sprint('\\def\\tmpsmsub{1}') ; s = string.gsub(s, 'size=small', '')
      end
      if t == 'normal' then
        tex.sprint('\\def\\tmpsmsub{0}') ; s = string.gsub(s, 'size=normal', '')
      end
    end
  end
  s = string.gsub(s, ',', '')
  if uneven == true then
    tex.sprint('\\def\\tmpreturn{-2}') ; nvt.tocbad = nvt.tocbad + 1
  elseif s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    nvt.tocbad = nvt.tocbad + 1 ; tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Parse \vrheadtext option (does not parse the text):
nvt.vrheadoption = function (s)
  local n, nn ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  s = string.gsub(s, ' ', '')
  if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
  elseif s == 'local' then tex.sprint('\\def\\tmpreturn{2}') ; string.gsub(s, 'local', '')
  elseif s == '' then tex.sprint('\\def\\tmpreturn{1}') -----
  else tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Parse \image path:
nvt.imagepath = function (s)
  local n, nn; local r = 1
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  s = string.gsub(s, ' ', '') ----- utf8
  if s == 'novelette-devtest.png' then tex.sprint('\\def\\tmplabel{' .. s .. '}') ; r = 2
  elseif s == 'novelette-osg.png' then tex.sprint('\\def\\tmplabel{' .. s .. '}') ; r = 2
  elseif s == 'novelette-osm.png' then tex.sprint('\\def\\tmplabel{' .. s .. '}') ; r = 2
  elseif s == 'novelette-scn.png' then tex.sprint('\\def\\tmplabel{' .. s .. '}') ; r = 2
  elseif s == 'novelette-scw.png' then tex.sprint('\\def\\tmplabel{' .. s .. '}') ; r = 2
  elseif s == 'novelette-specg.png' then tex.sprint('\\def\\tmplabel{' .. s .. '}') ; r = 2
  elseif s == 'novelette-specm.png' then tex.sprint('\\def\\tmplabel{' .. s .. '}') ; r = 2
  else
    local a, n ; local r = 1 ; local label = ''
    if a ~= '' then
      label = string.gsub(s, '.*/', '') ----- utf8
      local e = utf8.len(label)
      if e > 32 then
        local b = utf8.offset(label, e - 32)
        label = string.sub(label, b, e) ----- utf8
      end
    end
    tex.sprint('\\def\\tmplabel{' .. label .. '}') -----
    if s == '' then r = -1 end
    if string.find(s, '~') then r = 0 end
    if string.find(s, '%.%.') then r = 0 end
    if string.find(s, '\\') then r = 0 end
    if string.find(s, '//') then r = 0 end
    if string.find(s, ':') then r = 0 end
    if not string.find(s, '%.png$') then r = 0 end
    if 'link' == lfs.symlinkattributes(s, 'mode') then r = 0 end
    s = string.gsub(s, '^%./', '') -- remove initial ./ if present
    _, n = string.gsub(s, '/', '') ; if n > 5 then r = 0 end -- max 5 folder levels
    if uneven == true then r = -2 end
  end
  tex.sprint('\\def\\tmpimagereturn{' .. r .. '}')
end
--


-- Parse \image option for paragraph image:
nvt.imageoptionpar = function (s)
  local a, t, f, l, ll, n
  s = string.gsub(s, ' ', '') ; s = s .. ',' ; s = string.gsub(s, 'lines=', 'line=')
  a, n = string.gsub(s, '.*align=', '') ; a = string.gsub(a, ',.*', '')
  if n == 1 then
    if a == 'center' then
      tex.sprint('\\def\\tmpalign{0}') ; s = string.gsub(s, 'align=center', '')
    elseif a == 'left' then
      tex.sprint('\\def\\tmpalign{1}') ; s = string.gsub(s, 'align=left', '')
    elseif a == 'right' then
      tex.sprint('\\def\\tmpalign{2}') ; s = string.gsub(s, 'align=right', '')
    end
  end
  if n == 0 then tex.sprint('\\def\\tmpalign{-1}') end
  t, n = string.gsub(s, '.*tweak=', '') ; t = string.gsub(t, ',.*', '')
  if n == 1 then
    if t == 'mid' then
      tex.sprint('\\def\\tmptweak{0}') ; s = string.gsub(s, 'tweak=mid','')
    elseif t == 'up' then
      tex.sprint('\\def\\tmptweak{1}') ; s = string.gsub(s, 'tweak=up','')
    elseif t == 'down' then
      tex.sprint('\\def\\tmptweak{2}') ; s = string.gsub(s, 'tweak=down','')
    end
  end
  f, n = string.gsub(s, '.*float=', '') ; f = string.gsub(f, ',.*','')
  if n == 1 then
    if f == 'none' then
      tex.sprint('\\def\\tmpfloat{0}') ; s = string.gsub(s, 'float=none', '')
    elseif f == 'here' then
      tex.sprint('\\def\\tmpfloat{1}') ; s = string.gsub(s, 'float=here', '')
    elseif f == 'top' then
      tex.sprint('\\def\\tmpfloat{2}') ; s = string.gsub(s, 'float=top', '')
    elseif f == 'bottom' then
      tex.sprint('\\def\\tmpfloat{3}') ; s = string.gsub(s, 'float=bottom', '')
    end
  end
  l, n = string.gsub(s, '.*line=', '') ; l = string.gsub(l, ',.*', '')
    if n == 1 then
    ll = l ; l = tonumber(l) -- tonumber may change format; preserve original as ll.
    if l and l == math.floor(l) and l >=2 and l <= nvt.lines then
      tex.sprint('\\def\\tmplines{' .. ll .. '}') ; s = string.gsub(s, 'line=' .. ll, '')
    end
  end
  s = string.gsub(s, ',', '')
  if s == '' and n == 1 then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Parse \image option for inline image within \styleN:
nvt.imageoptioninstyle = function (s)
  local t, w, ww, l, ll, n
  s = string.gsub(s, ' ', '') ; s = s .. ',' ; s = string.gsub(s, 'lines=', 'line=')
  t, n = string.gsub(s, '.*tweak=', '') ; t = string.gsub(t, ',.*', '')
  if n == 1 then
    if t == 'mid' then
      tex.sprint('\\def\\tmptweak{0}') ; s = string.gsub(s, 'tweak=mid','')
    elseif t == 'up' then
      tex.sprint('\\def\\tmptweak{1}') ; s = string.gsub(s, 'tweak=up','')
    elseif t == 'down' then
      tex.sprint('\\def\\tmptweak{2}') ; s = string.gsub(s, 'tweak=down','')
    end
  end
  w, n = string.gsub(s, '.*width=', '') ; w = string.gsub(w, ',.*', '')
    if n == 1 then
    ww = w ; w = tonumber(w) -- tonumber may change format; preserve original as ww.
    if w and w > 0 and w <= 1 then
      tex.sprint('\\def\\tmpwidth{' .. ww .. '}') ; s = string.gsub(s, 'width=' .. ww, '')
    end
  end
  l, n = string.gsub(s, '.*line=', '') ; l = string.gsub(l, ',.*', '')
    if n == 1 then
    ll = l ; l = tonumber(l) -- tonumber may change format; preserve original as ll.
    if l and l == math.floor(l) and l >= 2 and l <= nvt.lines then
      tex.sprint('\\def\\tmplines{' .. ll .. '}') ; s = string.gsub(s, 'line=' .. ll, '')
    end
  end
  s = string.gsub(s, ',', '')
  if s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Parse \image option for inline image within \scene:
nvt.imageoptioninscene = function (s)
  local t, w, ww, l, n
  s = string.gsub(s, ' ', '') ; s = s .. ',' ; s = string.gsub(s, 'lines=', 'line=')
  t, n = string.gsub(s, '.*tweak=', '') ; t = string.gsub(t, ',.*', '')
  if n == 1 then
    if t == 'mid' then
      tex.sprint('\\def\\tmptweak{0}') ; s = string.gsub(s, 'tweak=mid','')
    elseif t == 'up' then
      tex.sprint('\\def\\tmptweak{1}') ; s = string.gsub(s, 'tweak=up','')
    elseif t == 'down' then
      tex.sprint('\\def\\tmptweak{2}') ; s = string.gsub(s, 'tweak=down','')
    end
  end
  w, n = string.gsub(s, '.*width=', '') ; w = string.gsub(w, ',.*', '')
    if n == 1 then
    ww = w ; w = tonumber(w) -- tonumber may change format; preserve original as ww.
    if w and w > 0 and w <= 1 then
      tex.sprint('\\def\\tmpwidth{' .. ww .. '}') ; s = string.gsub(s, 'width=' .. ww, '')
    end
  end
  if string.find(s, 'line') then
    l, n = string.gsub(s, '.*line=', '') ; l = string.gsub(l, ',.*', '')
    if n == 1 then s = string.gsub(s, 'line=' .. l, '') end
    tex.sprint('\\def\\tmpignl{1}')
  else
    tex.sprint('\\def\\tmpignl{0}')
  end
  s = string.gsub(s, ',', '')
  if s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Check that a \subdoc call does not re-use same path/filename:
nvt.norepeatsubdoc = function (s)
  local n, nn ; local ok = true ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  s = string.gsub(s, ' ', '') ----- utf8
  local m = string.gsub(s, ':.*', '')
  local t = string.gsub(s, '^' .. m .. ':', '')
  local v = #nvt.subdocs
  for n = 1, v do
    if t == nvt.subdocs[n] then ok = false end
  end
  if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
  elseif ok == true then
    table.insert(nvt.subdocs, t) ; tex.sprint('\\def\\tmpt{}\\def\\tmpreturn{1}')
  else
    nvt.good = false ; tex.sprint('\\def\\tmpt{' .. t .. '}\\def\\tmpreturn{0}')
  end
end
--


-- Parse subdoc file paths:
nvt.thisdoc = function (s)
  local p, f, d, t, m, n, nn ; local e = '' ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  s = string.gsub(s, ' ', '') ----- utf8
  if string.find(s, '%.%.') then
    e = 'Cannot use .. in thisdoc path.'
  end
  if string.find(s, '\\') then
    e = 'Cannot use backslash in thisdoc path.'
  end
  if string.find(s, '//') then
    e = 'Cannot double // in thisdoc path.'
  end
  if string.find(s, ':') then
    e = 'Cannot use colon : in thisdoc path.'
  end
  m = string.gsub(s, '>.*', '')
  if m == 'F' then tex.sprint('\\def\\tmpmatter{frontmatter}')
  elseif m == 'M' then tex.sprint('\\def\\tmpmatter{mainmatter}')
  elseif m == 'B' then tex.sprint('\\def\\tmpmatter{backmatter}')
  else
    tex.sprint('\\def\\tmpmatter{unknown}')
    e = 'Missing F> or M> or B> at start of thisdoc path.'
  end
  s = string.gsub(s, '^' .. m .. '>', '') ; s = string.gsub(s, '^%./', '')
  if string.find(s, '^/') then
    e = 'Cannot begin thisdoc path with / (no absolute path).'
  end
  if not string.find(s, '%.tex$') then
    e = 'Filename for thisdoc is missing .tex file extension.'
  end
  if 'link' == lfs.symlinkattributes(s, 'mode') then
    e = 'Path to thisdoc cannot be symlink (soflink).'
  end
  _, n = string.gsub(s, '/', '') ; if n > 5 then
    e = 'Too many folder levels for thisdoc relative to maindoc. Limit 5.'
  end
  if n == 0 or n > 5 then d = ''
  elseif n == 1 then d = '../'
  elseif n == 2 then d = '../../'
  elseif n == 3 then d = '../../../'
  elseif n == 4 then d = '../../../../'
  elseif n == 5 then d = '../../../../../'
  end
  t = string.gsub(s, '.*/', '') ----- utf8
  p = nvt.utf8_reverse(s)
  m = string.match(p, '/.*') ----- utf8
  m = nvt.utf8_reverse(m)
  p = string.gsub(m, '/$', '') -----  utf8
  if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
  elseif e == '' then
    tex.sprint('\\def\\tmpthisdocfile{' .. t .. '}')
    tex.sprint('\\def\\tmpthisdocpath{' .. p .. '}')
    tex.sprint('\\def\\tmpmaindocpath{' .. d .. '}')
    tex.sprint('\\def\\tmpreturn{1}\\def\\tmpmsg{}')
  else
    nvt.good = false ; tex.sprint('\\def\\tmpreturn{0}\\def\\tmpmsg{' .. e .. '}')
  end
end
--


-- Parse \mode setting:
nvt.mode = function (s)
  local n, nn ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  if nvt.didmode == true then
    tex.sprint('\\def\\tmpreturn{-1}') ; nvt.good = false
  else
    s = string.gsub(s, ' ', '') ; s = string.gsub(s, ',', '')
    tex.sprint('\\begingroup\\makeatletter')
    if s == 'draft' then s = string.gsub(s, 'draft', '') end
    if s == 'preview' then
      s = string.gsub(s, 'preview', '')
      if s == '' then
        tex.sprint('\\gdef\\nvt@titleprefix{PREVIEW: }')
        tex.sprint('\\global\\nvt@draftfalse\\global\\nvt@previewtrue')
        nvt.currentmode = 'preview' ; nvt.startmode = 'preview'
      end
    end
    if s == 'final' then
      s = string.gsub(s, 'final', '')
      if s == '' then
        tex.sprint('\\gdef\\nvt@titleprefix{}')
        tex.sprint('\\global\\nvt@draftfalse\\global\\nvt@finaltrue')
        nvt.currentmode = 'final' ; nvt.startmode = 'final'
      end
    end
    if s == 'dev' then
      s = string.gsub(s, 'dev', '')
      if s == '' then
        tex.sprint('\\gdef\\nvt@titleprefix{DEV TEST: }')
        tex.sprint('\\global\\nvt@draftfalse\\global\\nvt@devtrue')
        nvt.currentmode = 'dev' ; nvt.startmode = 'dev'
      end
    end
    if s == 'usl' then
      s = string.gsub(s, 'usl', '')
      if s == '' then
        tex.sprint('\\gdef\\nvt@titleprefix{}')
        tex.sprint('\\global\\nvt@draftfalse\\global\\nvt@usltrue')
        nvt.currentmode = 'usl' ; nvt.startmode = 'usl'
      end
    end
    tex.sprint('\\endgroup')
    if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
    elseif s == '' then
      tex.sprint('\\def\\tmpreturn{1}') ; nvt.didmode = true
    else
      nvt.good = false ; tex.sprint('\\def\\tmpreturn{0}')
    end
  end
end
--


-- Parse class option (usually empty):
nvt.classopt = function (s)
  local c, v, n, nn ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  s = string.gsub(s, ' ', '') ; s = s .. ',' ; local v, n
  if string.find(s, 'image') or string.find(s, 'images') then
    nvt.imageclass = true ; s = string.gsub(s, 'images', '') ; s = string.gsub(s, 'image', '')
    tex.sprint('\\begingroup\\makeatletter\\global\\nvt@imageclasstrue\\endgroup')
  end
  if string.find(s, 'variant=') then
    v, n = string.gsub(s, '.*variant=', '') ; v = string.gsub(v, ',.*', '')
    if n == 1 then
      s = string.gsub(s, 'variant=' .. v, '') ; nvt.clsvar = v
      tex.sprint('\\begingroup\\makeatletter\\gdef\\nvt@clsvar{' .. v .. '}\\endgroup')
    end
  end
  s = string.gsub(s, ',', '')
  if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
  elseif s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    nvt.good = false ; tex.sprint('\\def\\tmpreturn{0}')
  end
end
--


-- Get directory of novelette.cls file:
nvt.getclassdir = function ()
  local clspath = status.filename ; local abspath = './'
  if clspath and lfs.attributes(clspath) then
    abspath = (lfs.attributes(clspath) and clspath) or kpse.find_file(clspath)
  end
  nvt.classdir = abspath:match("^(.*[/\\])") or "./"
end
--


-- Inspect typeset page for forbidden characters:
nvt.get_page_glyphs = function (h,n)
  local p = ' on PDFpage ' .. tex.getcount('c@page') .. '.'
  for t in node.traverse(h) do
    if t.id == HLIST or t.id == VLIST then nvt.get_page_glyphs(t.list,n+1) end
    if t.id == GLYPH then
      if t.char == 43981 or t.char == 983040 or t.char == 65533 then
        nvt.notdef = nvt.notdef + 1
      elseif t.char == 184 then -- cedilla is stand-in for "
        texio.write_nl('! Warning: quotedbl or stand-alone cedilla' .. p .. '\n')
        nvt.qq = nvt.qq + 1
      elseif t.char ==  65532 then
        texio.write_nl('! Warning: \\todo symbol' .. p .. '\n')
        nvt.todo = nvt.todo + 1 ; nvt.good = false
      end
    end
  end
end
-- can also look for t.char=983040 (.notdef assigned to F0000) and related for FFFC and FFFD.
luatexbase.add_to_callback('pre_linebreak_filter',
  function(h)
    nvt.get_page_glyphs(h,0) 
    return true 
  end, 'my_page_glyphs')
--


-- Parse \headstyle:
nvt.headstyle = function (s)  ---- need to add check for multiple use
  s = s .. ',' ; s = string.gsub(s, ' ', '') ; s = string.gsub(s, '"', '')
  local n, nn, a, t, f, c, x, xx, min, max, sk ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  tex.sprint('\\begingroup\\makeatletter')
  if string.find(s, 'deco=') then -- only head chooses deco
    d, n = string.gsub(s, '.*deco=', '') ; d = string.gsub(d, ',.*', '')
    if n == 1 then
      if d == 'none' then
        s = string.gsub(s, 'deco=none', '') ; tex.sprint('\\gdef\\nvt@pndeco{}')
      elseif d == 'bar' then
        s = string.gsub(s, 'deco=bar', '') ; tex.sprint('\\gdef\\nvt@pndeco{|}')
      elseif d == 'bullet' then
        s = string.gsub(s, 'deco=bullet', '') ; tex.sprint('\\gdef\\nvt@pndeco{{\\char"2022}')
      elseif d == 'square' then
        s = string.gsub(s, 'deco=square', '') ; tex.sprint('\\gdef\nvt@pndeco{{\\char"25AA}}')
      elseif d == 'lozenge' then
        s = string.gsub(s, 'deco=lozenge', '') ; tex.sprint('\\gdef\\nvt@pndeco{{\\char"25CA}}')
      elseif d == 'dash' then
        s = string.gsub(s, 'deco=dash', '') ; tex.sprint('\\gdef\\nvt@pndeco{{\\char"2013}}')
      end
    end
  end
  if string.find(s, 'track=') then
    t, n = string.gsub(s, '.*track=', '') ; t = string.gsub(t, ',.*', '')
    if n == 1 and t ~= '' then
      t = tonumber(t)
      if t and t >= 0 and t <= 9 then
        s = string.gsub(s, 'track=' .. t, '') ; nvt.headtrack = t
      end
    end
  end
  if string.find(s, 'font=') then
    f, n = string.gsub(s, '.*font=', '') ; f = string.gsub(f, ',.*', '')
    f = string.gsub(f, ',', '')
    if n == 1 then
      if string.find(nvt.allfonts, f) then
        s = string.gsub(s, 'font=' .. f, '')
        tex.sprint('\\gdef\\nvt@headfont{\\nvt@' .. f .. '}' ) ; nvt.headfont = f
        tex.sprint('\\global\\nvt@use' .. f .. 'true')
        if f == 'main' then nvt.headital = true else nvt.headital = false end 
      end
    end
  end
  sk = nvt.space[nvt.headfont] + 0.02 * nvt.headtrack
  tex.sprint('\\gdef\\nvt@headspaceskip{' .. sk .. 'em}')
  if string.find(s, 'scale=') then
    x, n = string.gsub(s, '.*scale=', '') ; x = string.gsub(x, ',.*', '')
    if n == 1 and x ~= '' then
      xx = '' .. x -- because tonumber may add preceding 0.
      x = tonumber(x)
      if x and x >= 0.83 and x <= 1 then
        s = string.gsub(s, 'scale=' .. xx, '') ; nvt.headscale = x
      end
    end
  end
  if string.find(s, 'feat=') then
    c, n = string.gsub(s, '.*feat=', '') ; c = string.gsub(c, ',.*', '')
    s = string.gsub(s, 'title', 'titl')
    if n == 1 then
      if c == 'none' then
        s = string.gsub(s, 'feat=none', '')
        tex.sprint('\\gdef\\nvt@headfeat{'
          .. 'Scale=' .. nvt.headscale .. ',LetterSpace=' .. nvt.headtrack .. '}')
        tex.sprint('\\gdef\\nvt@pnfeat{Scale=' .. nvt.headscale .. '}\\gdef\\nvt@headcn{none}')
      end
      if c == 'smcp' then
        s = string.gsub(s, 'feat=smcp', '')
        tex.sprint('\\gdef\\nvt@headfeat{RawFeature={+smcp},'
          .. 'Scale=' .. nvt.headscale .. ',LetterSpace=' .. nvt.headtrack .. '}')
        tex.sprint('\\gdef\\nvt@pnfeat{Scale='
          .. nvt.headscale .. ',RawFeature={+smcp}}\\gdef\\nvt@headcn{smcp}')
      end
      if c == 'onum' then
        s = string.gsub(s, 'feat=onum', '')
        tex.sprint('\\gdef\\nvt@headfeat{RawFeature={+onum},'
          .. 'Scale=' .. nvt.headscale .. ',LetterSpace=' .. nvt.headtrack .. '}')
        tex.sprint('\\gdef\\nvt@pnfeat{Scale='
          .. nvt.headscale .. ',RawFeature={+onum}}\\gdef\\nvt@headcn{onum}')
      end
      if c == 'smon' then
        s = string.gsub(s, 'feat=smon', '')
        tex.sprint('\\gdef\\nvt@headfeat{RawFeature={+smcp,+onum},'
          .. 'Scale=' .. nvt.headscale .. ',LetterSpace=' .. nvt.headtrack .. '}')
        tex.sprint('\\gdef\\nvt@pnfeat{Scale='
          .. nvt.headscale .. ',RawFeature={+smcp,+onum}}\\gdef\\nvt@headcn{smon}')
      end
      if c == 'titl' then
        s = string.gsub(s, 'feat=titl', '') ; nvt.headital = false
        tex.sprint('\\gdef\\nvt@headfeat{RawFeature={+titl},'
          .. 'Scale=' .. nvt.headscale .. ',LetterSpace=' .. nvt.headtrack .. '}')
        tex.sprint('\\gdef\\nvt@pnfeat{Scale='
          .. nvt.headscale .. ',RawFeature={+titl}}\\gdef\\nvt@headcn{titl}')
      end
      if c == 'dflt' then
        s = string.gsub(s, 'feat=dflt', '') ; nvt.headital = false
        tex.sprint('\\gdef\\nvt@headfeat{RawFeature={+titl},'
          .. 'Scale=' .. nvt.headscale .. ',LetterSpace=' .. nvt.headtrack .. '}')
        tex.sprint('\\gdef\\nvt@pnfeat{Scale='
          .. nvt.headscale .. ',RawFeature={+titl}}\\gdef\\nvt@headcn{dflt}')
      end
    end
  end
  if nvt.headital == false then
    tex.sprint('\\gdef\\nvt@headital{\\def\\textit##1{##1}}')
  else
    tex.sprint('\\gdef\\nvt@headital{}')
  end
  s = string.gsub(s, ',', '')
  tex.sprint('\\endgroup')
  if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
  elseif s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Parse \setstyleN for N = 0-9:
nvt.setstyle = function (N, s) -- style number, setting
  s = s .. ',' ; s = string.gsub(s, ' ', '')
  local n, nn, m, mm, mmm, t, tt, a, f, c, h, d, otf ; local ok = true ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  N = tonumber(N) ; if not N then ok = false end
  if nvt.didstyle[N] == true then ok = false else nvt.didstyle[N] = true end
  if nvt.preamble == false then ok = false end
  if ok == true and string.find(s, 'scale=') then
    m, n = string.gsub(s, '.*scale=', '') ; m = string.gsub(m, ',.*', '') ; mm = m
    if n == 1 and m ~= '' then
      m = tonumber(m)
      if m and m >= 1 and m <= 6 then
        s = string.gsub(s, 'scale=' .. mm, '') ; nvt.stylescale[N] = mm
      end
    end
  end
  if ok == true and string.find(s, 'align=') then
    a, n = string.gsub(s, '.*align=', '') ; a = string.gsub(a, ',.*', '')
    if n == 1 then
      if (a == 'left' or a == 'right' or a == 'center') then
        s = string.gsub(s, 'align=' .. a, '')
      end
      if a == 'left' then
        string.gsub(s, 'align=left', '')
        nvt.styleleft[N] = '' ; nvt.styleright[N] = '\\hfill'
      elseif a == 'right' then
        string.gsub(s, 'align=right', '')
        nvt.styleleft[N] = '\\hfill' ; nvt.styleright[N] = ''
      elseif a == 'center' then
        string.gsub(s, 'align=center', '')
        nvt.styleleft[N] = '\\hfill' ; nvt.styleright[N] = '\\hfill'
      end
    end
  end
  if ok == true and string.find(s, 'track=') then
    t, n = string.gsub(s, '.*track=', '') ; t = string.gsub(t, ',.*', '') ; tt = t
    if n == 1 and t ~= '' then
      t = tonumber(t)
      if t and t >= 0 and t <= 9 then
        s = string.gsub(s, 'track=' .. t, '') ; nvt.styletrack[N] = tt
      end
    end
  end
  if ok == true and string.find(s, 'font=') then
--    if nvt.imageclass == true then
-----
--    else
      f, n = string.gsub(s, '.*font=', '') ; f = string.gsub(f, ',.*', '')
      f = string.gsub(f, ',', '') ; f = string.gsub(f, '"', '')
      if n == 1 then
        if string.find(nvt.allfonts, f) then
          s = string.gsub(s, 'font=' .. f, '') ; s = string.gsub(s, 'font="' .. f .. '"', '')
          tex.sprint('\\begingroup\\makeatletter\\global\\nvt@use' .. f .. 'true\\endgroup')
          nvt.stylefont[N] = f ; nvt.usefont[f] = true ; nvt.stylespace[N] = nvt.space[f]
        end
      end
    end
--  end
--
  if ok == true and nvt.imageclass == true and string.find(s, 'gray=') then
-----
  end
--
  if ok == true and string.find(s, 'feat=') then -----
    c, n = string.gsub(s, '.*feat="?', '') ; c = string.gsub(c, '"?,.*', '') -----
    c = string.gsub(c, 'title', 'titl')
    if n == 1 then
--      if nvt.imageclass == true then
      -----
--      else ----- matbe re-do this so same syntax
        if c == ''  or c == 'none' then
          nvt.stylecn[N] = 'none' ; s = string.gsub(s, 'feat=none', '')
          otf = ''
        elseif c == 'smcp' then
          nvt.stylecn[N] = 'smcp' ; s = string.gsub(s, 'feat=smcp', '')
          otf = '+smcp'
        elseif c == 'onum' then
          nvt.stylecn[N] = 'onum' ; s = string.gsub(s, 'feat=onum', '')
          otf = '+onum'
        elseif c == 'smon' then
          nvt.stylecn[N] = 'smon' ; s = string.gsub(s, 'feat=smon', '')
          otf = '+smcp,+onum'
        elseif c == 'titl' then
          nvt.stylecn[N] = 'titl' ; s = string.gsub(s, 'feat=titl', '')
          otf = '+titl'
        end
        nvt.styleraw[N] = 'RawFeature={' .. otf .. '}'
      end
--    end
  end
  s = string.gsub(s, ',', '') ; s = string.gsub(s, '"', '')
  if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
  elseif s == '' and ok == true then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Parse \styleN for N = 0-9:
nvt.style = function (N,s) -- style number, option
  local d, h, a, b, n, nn, m ; local p = '' ; local q = '' ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  N = tonumber(N) ; s = string.gsub(s, ' ', '')
  if nvt.preamble == true then tex.sprint('\\def\\tmpreturn{-99}') ; nvt.good = false
  elseif (not N or N < 0 or N > 9) then
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  else
    tex.sprint('\\def\\tmpscale{' .. nvt.stylescale[N] .. '}')
    d = 0.26 * nvt.stylescale[N] * nvt.em
    h = (0.65 * nvt.stylescale[N] * nvt.em) + (2 * d)
    local ssp = nvt.space[nvt.stylefont[N]] + 0.02 * nvt.styletrack[N]
    tex.sprint('\\def\\tmph{' .. h .. 'pt}\\def\\tmpd{' .. d .. 'pt}')
    tex.sprint('\\def\\tmpleft{' .. nvt.styleleft[N] .. '}')
    tex.sprint('\\def\\tmpright{' .. nvt.styleright[N] .. '}')
    tex.sprint('\\def\\tmptrack{' .. nvt.styletrack[N] .. '}')
    tex.sprint('\\def\\tmpfn{' .. nvt.stylefont[N] .. '}')
    tex.sprint('\\begingroup\\makeatletter\\gdef\\tmpfont{\\nvt@'
      .. nvt.stylefont[N] .. '}\\endgroup')
    tex.sprint('\\def\\tmpspace{' .. ssp .. '}')
    tex.sprint('\\def\\tmpraw{' .. nvt.styleraw[N] .. '}')
    tex.sprint('\\def\\tmpreturn{1}')
  end
  if s ~= '' then
    s = s .. ','
    if string.find(s, 'above=') then
      a, n = string.gsub(s, '.*above=', '') ; a = string.gsub(a, ',.*', '')
      _, m = string.find(a, '%d')
      if n == 1 and m <= 1 then
        p = string.gsub(a, '%D', '') ; q = string.gsub(a, p, '')
        local pp = tonumber(p) ; p = 0.76 + (pp - 1)*0.655
        tex.sprint('\\def\\tmphtabove{' .. p .. 'pt}')
        if string.find(a, 'w') then
          tex.sprint('\\def\\tmpwabove{1}') ; q = string.gsub(q, 'w', '')
        end
        if string.find(a, 'u') then
          tex.sprint('\\def\\tmpuabove{1}') ; q = string.gsub(q, 'u', '')
        end
        s = string.gsub(s, 'above=' .. a, '')
      end
    end
    if string.find(s, 'below=') then
      b, n = string.gsub(s, '.*below=', '') ; b = string.gsub(b, ',.*', '')
      _, m = string.find(b, '%d')
      if n == 1 and m <= 1 then
        p = string.gsub(b, '%D', '') ; q = string.gsub(b, p, '')
        local pp = tonumber(p) ; p = 0.76 + (pp - 1)*0.655
        tex.sprint('\\def\\tmphtbelow{' .. p .. 'pt}')
        if string.find(b, 'w') then
          tex.sprint('\\def\\tmpwbelow{1}') ; q = string.gsub(q, 'w', '')
        end
        if string.find(b, 'u') then
          tex.sprint('\\def\\tmpubelow{1}') ; q = string.gsub(q, 'u', '')
        end
        s = string.gsub(s, 'below=' .. b, '')
      end
    end
    s = string.gsub(s, ',', '')
    if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
    elseif s == '' then
      tex.sprint('\\def\\tmpreturn{1}')
    else
      tex.sprint('\\def\\tmpreturn{-3}') ; nvt.good = false
    end
  end
end
--


-- Parse \line argument:
nvt.line = function (s)
  local n, nn ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  s = string.gsub(s, ' ', '') ; s = s .. ','
  local n, a, w, h, u ; local ww = 0.2 ; local h = 0.76
  if string.find(s, 'align=') then
    a, n = string.gsub(s, '.*align=', '') ; a = string.gsub(a, ',.*', '')
    if n == 1 and a == 'left' then
      tex.sprint('\\def\\tmpleft{}\\def\\tmpright{\\hfill}')
      s = string.gsub(s, 'align=left', '')
    elseif n == 1 and a == 'right' then
      tex.sprint('\\def\\tmpleft{\\hfill}\\def\\tmpright{}')
      s = string.gsub(s, 'align=right', '')
    elseif n == 1 and a == 'center' then
      tex.sprint('\\def\\tmpleft{\\hfill}\\def\\tmpright{\\hfill}')
      s = string.gsub(s, 'align=center', '')
    end
  end
  if string.find(s, 'width=') then
    w, n = string.gsub(s, '.*width=', '') ; w = string.gsub(w, ',.*', '')
    if n == 1 then
      ww = tonumber(w)
      if ww and ww >= 0 and ww <= 1 then
        s = string.gsub(s, 'width=' .. w, '')
        tex.sprint('\\def\\tmpwidth{' .. w .. '}')
      end
    end
  end
  if string.find(s, 'height=') then
    h, n = string.gsub(s, '.*height=', '') ; h = string.gsub(h, ',.*', '')
    if n == 1 then
      hh = tonumber(h)
      if hh and hh >= 1 and hh <= 9 then
        s = string.gsub(s, 'height=' .. h, '')
        h = 0.76 + (hh - 1) * 0.655
        tex.sprint('\\def\\tmpheight{' .. h .. 'pt}')
      end
    end
  end
--  u = 0.21*nvt.em - 0.5*((hh - 1) * 0.655) -----
  u = (0.21 * nvt.em) + (0.5 * h) -----
  tex.sprint('\\def\\tmpup{' .. u .. 'pt}')
  s = string.gsub(s, ',', '')
  if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
  elseif s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Parse \scene option:
nvt.scene = function (s)
  s = string.gsub(s, ' ', '') ; s = string.gsub(s, ',', '')
  local n, nn, a, g ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  if string.find(s, 'align=') then
    a, n = string.gsub(s, '.*align=', '')
    if n == 1 then
      if a == 'center' then
        tex.sprint('\\def\\tmpsceneleft{\\hfill}\\gdef\\tmpsceneright{\\hfill}')
        s = string.gsub(s, 'align=center', '')
      elseif a == 'left' then
        tex.sprint('\\def\\tmpsceneleft{}\\gdef\\tmpsceneright{\\hfill}')
        s = string.gsub(s, 'align=left', '')
      elseif a == 'right' then
        tex.sprint('\\def\\tmpsceneleft{\\hfill}\\gdef\\tmpsceneright{}')
        s = string.gsub(s, 'align=right', '')
      end
    end
  end
  if nvt.preamble == true then tex.sprint('\\def\\tmpreturn{-99}')
  elseif uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
  elseif s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Parse \scenestyle:
nvt.scenestyle = function (s)
  s = s .. ',' ; s = string.gsub(s, ' ', '') ; s = string.gsub(s, ',', '')
  local n, nn, t, a, f, c, x, xx, ok ; local miss = '' ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  local min = 1 ; local max = 1.5
  if nvt.didscenestyle == true then ok = false else nvt.didscenestyle = true ; ok = true end
  if nvt.preamble == false then ok = false end
  tex.sprint('\\begingroup\\makeatletter')
  if ok == true and string.find(s, 'align=') then
    a, n = string.gsub(s, '.*align=', '') ; a = string.gsub(a, ',.*', '')
    if n == 1 then
      if a == 'center' then
        tex.sprint('\\gdef\\nvt@sceneleft{\\hfill}\\gdef\\nvt@sceneright{\\hfill}')
        s = string.gsub(s, 'align=center', '')
      elseif a == 'left' then
        tex.sprint('\\gdef\\nvt@sceneleft{}\\gdef\\nvt@sceneright{\\hfill}')
        s = string.gsub(s, 'align=left', '')
      elseif a == 'right' then
        tex.sprint('\\gdef\\nvt@sceneleft{\\hfill}\\gdef\\nvt@sceneright{}')
        s = string.gsub(s, 'align=right', '')
      end
    end
  end
  tex.sprint('\\endgroup')
  if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
  elseif s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Parse \footnotestyle:
nvt.footnotestyle = function (s)
  local ok = false ; local uneven = false
  _, n = string.gsub(s, '"', '') ; if not n then n = 0 end
  nn = tonumber(n) ; nn = nn / 2
  if math.floor(nn) ~= nn then ok = false ; uneven = true end
  if nvt.didfootnotestyle == true then
    tex.sprint('\\def\\tmpreturn{-1}') ; nvt.good = false
  else
    tex.sprint('\\begingroup\\makeatletter')
    s = string.gsub(s, ' ', '') ; s = string.gsub(s, ',', '') ; s = string.gsub(s, 'indent=', '')
    if s == 'none' then ok = true ; tex.sprint('\\gdef\\nvt@fnindent{0}') end
    if s == 'away' then ok = true ; tex.sprint('\\gdef\\nvt@fnindent{1}') end
    if s == 'both' then ok = true ; tex.sprint('\\gdef\\nvt@fnindent{2}') end
    if s == 'near' or s == '' then ok = true ; tex.sprint('\\gdef\\nvt@fnindent{3}') end
    nvt.didfootnotestyle = true
    tex.sprint('\\endgroup')
    if uneven == true then tex.sprint('\\def\\tmpreturn{-2}')
    elseif ok == true then
      tex.sprint('\\def\\tmpreturn{1}')
    else
      tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
    end
  end
end
--


-- From 'lua-typo' by Daniel Flipo:
nvt.utf8_reverse = function (s)
  if utf8.len(s) > 1 then
    local so = ''
    for p, c in utf8.codes(s) do so = utf8.char(c) .. so end
    s = so
  end
  return s
end
nvt.utf8_sub = function (s,i,j)
  i = utf8.offset(s,i) ; j = utf8.offset(s,j+1) - 1
  return string.sub(s,i,j)
end
--


-- Count missing characters, and flag bad. Hat tip to user 'wipet'.
-- Note that an explicit {\char"FFFD} does not trigger this, because all Novelette fonts have it:
luatexbase.add_to_callback('glyph_not_found', function(id,char)
  local tc, tcu, tc2, tc3, sf, su, sc ; nvt.good = false
  tcu = string.format('%s U+%.4X', utf8.char(char), char) ; tc = string.gsub(tcu, '.*U%+', '')
  tc2 = string.gsub(tc,'..$','') ; tc3 = string.gsub(tc,'^..','') ; tc3 = string.gsub(tc3,'.$','')
  if tc2=='02' and string.find('BCDEF',tc3) then
    sf = string.format('%s (U+%.4X)', utf8.char(char), char)
    sc = 'Combining diacritical mark  ' .. sf .. ' unavailable.\n'
  elseif tc2 == '03' and string.find('0123456',tc3) then
    sf = string.format('%s (U+%.4X)', utf8.char(char), char)
    sc = 'Combining diacritical mark  ' .. sf .. ' unavailable.\n'
  else
    su = string.format('U+%.4X', char)
    sc = 'Unicode character ' .. su .. ' unavailable in Novelette fonts.'
  end
  texio.write_nl('! Warning: ' .. sc .. '\n')
  if sc and string.find(sc, 'Combining') and not string.find(nvt.nodialist, 'Combining') then
    nvt.nodialist = nvt.nodialist .. sc .. '\n'
  end
  if su and not string.find(nvt.misslist, su) and not string.find(nvt.misslist, 'and others') then
    if string.len(nvt.misslist) < 40 then
      nvt.misslist = nvt.misslist .. su .. ' '
    else
      nvt.misslist = nvt.misslist .. ' and others.'
    end
  end
end, 'miss_chars')
--


-- Validate image file:
function nvt.validateimage (s)
-----
  local img = io.open(s, 'rb')
  if img then
    local r = img:read(24) ; local ok = true
    local csb = '' -- comma-separated decimal codes for bytes
    local sep = ''
    for decbyte,_ in string.bytes(r) do ----- what is the _ is it index number?
      csb = csb .. sep .. decbyte
      sep = ","
    end
    local cm = '' ----- color model string.bytesat
    local cd = '' ----- color depth
    local cr = '' ----- resolution
    local ch = '' ----- chunk starting data
-----
    if ok == true then
      tex.sprint('\\def\\tmpvalid{1}')
    else
      nvt.good = false ; tex.sprint('\\def\\tmpvalid{0}')
    end
  else
    nvt.good = false ; tex.sprint('\\def\\tmpvalid{-1}')
  end
end
--


-- Parse option of block environment:
function nvt.block (s,d)
  local n, size, font, a, l, r, ln, rn
  s = string.gsub(s, ' ', '') ; s = s .. ','
  size, n = string.gsub(s, '.*size=', '') ; size = string.gsub(size, ',.*', '')
  if n == 1 then
    if d == "D" then
      if size == 'normal' then
        tex.sprint('\\def\\tmpblocksize{0}') ; s = string.gsub(s, 'size=normal', '')
      elseif size == 'small' then
        tex.sprint('\\def\\tmpblocksize{1}') ; s = string.gsub(s, 'size=small', '')
        local t = 0.125 * nvt.em ; tex.sprint('\\def\\tmpsmtop{' .. t .. 'pt}')
      end
    else
      if size == 'small' then tex.sprint('\\def\\tmpblocksize{-2}') end
    end
  else
    tex.sprint('\\def\\tmpblocksize{0}')
  end
  a, n = string.gsub(s, '.*align=', '') ; a = string.gsub(a, ',.*', '')
  if n == 1 then
    if a == 'justify' then
      tex.sprint{'\\def\\tmpblockalign{0}'} ; s = string.gsub(s, 'align=justify', '')
    elseif a == 'center' then
      tex.sprint{'\\def\\tmpblockalign{1}'} ; s = string.gsub(s, 'align=center', '')
    elseif a == 'left' then
      tex.sprint{'\\def\\tmpblockalign{2}'} ; s = string.gsub(s, 'align=left', '')
    elseif a == 'right' then
      tex.sprint{'\\def\\tmpblockalign{3}'} ; s = string.gsub(s, 'align=right', '')
    end
  else
    tex.sprint('\\def\\tmpblockalign{0}')
  end
  s = string.gsub(s, ',', '')
  _, n = string.gsub(s, '/', '')
  if n == 1 then
    l = string.gsub(s, '/.*', '') ; ln = tonumber(l)
    r = string.gsub(s, '.*/', '') ; rn = tonumber(r)
    if l == 'k' and r == 'k' then
      tex.sprint('\\def\\tmpkeyleft{1}\\def\\tmpkeyright{1}')
      s = string.gsub(s, 'k/k', '')
    elseif l == 'k' and rn and rn >= 0 and rn <= 8 then
      tex.sprint('\\def\\tmpkeyleft{1}\\def\\tmpblockright{' .. r .. '}')
      s = string.gsub(s, 'k/' .. r, '')
    elseif r == 'k' and ln and ln >= 0 and ln <= 8 then
      tex.sprint('\\def\\tmpblockleft{' .. l .. '}\\def\\tmpkeyright{1}')
      s = string.gsub(s, l .. '/k', '')
    elseif ln and rn and ln >= 0 and rn >= 0 and ln <= 8 and rn <= 8 then
      tex.sprint('\\def\\tmpblockleft{' .. l .. '}\\def\\tmpblockright{' .. r .. '}')
      s = string.gsub(s, l .. '/' .. r, '')
    else
      tex.sprint('\\def\\tmpblockleft{0}\\def\\tmpblockright{0}')
    end
  end
  if s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    nvt.good = false ; tex.sprint('\\def\\tmpreturn{0}')
  end
end
--


-- Parse option of toc environment:
nvt.toc = function (s)
  s = string.gsub(s, ' ', '') ; s = s .. ','
  local n, f, p, d
  if string.find(s, 'format=') then
    f, n = string.gsub(s, '.*format=', '') ; f = string.gsub(f, ',.*', '')
    if n == 1 then
      if f == 'center' then
        tex.sprint('\\def\\tmptocformat{0}')
        s = string.gsub(s, 'format=center', '')
      else
        local ff = tonumber(f)
        if ff and ff >= 0 and ff <= 8 then
          tex.sprint('\\def\\tmptocformat{1}\\def\\tmptocside{' .. f .. '}')
          s = string.gsub(s, 'format=' .. f, '')
        end
      end
    end
  end
  if string.find(s, 'pad=') then
    p, n = string.gsub(s, '.*pad=', '') ; p = string.gsub(p, ',.*', '')
    if n == 1 then
      local pp = tonumber (p)
      if pp and pp >= 0 and pp <= 1 then
        tex.sprint('\\def\\tmppad{' .. p .. '}')
        s = string.gsub(s, 'pad=' .. p, '')
      end
    end
  end
  s = string.gsub(s, 'dots=', 'dot=')
  if string.find(s, 'dot=') then
    d, n = string.gsub(s, '.*dot=', '') ; d = string.gsub(d, ',.*', '')
    if d == '0' and n == 1 then
      tex.sprint('\\def\\tmptocdots{0}') ; s = string.gsub(s, 'dot=0', '')
    end
    if d == '1' and n == 1 then
      tex.sprint('\\def\\tmptocdots{1}') ; s = string.gsub(s, 'dot=1', '')
    end
  end
  s = string.gsub(s, ',', '')
  if s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Report bad content in toc:
function nvt.tocend ()
  if nvt.tocbad > 0 then tex.sprint('\\def\\tmpbadtoc{' .. nvt.tocbad .. '}') end
  nvt.tocbad = 0
end
--


-- Parse option of component environment:
function nvt.component (s,p) -- option,bookpage
  s = string.gsub(s, ' ', '') ; s = s .. ',' ; local n, g, gg, id, idp, z, c, f, r
  tex.sprint('\\def\\tmpguide{' .. nvt.guide .. '}')
  if string.find(s, 'guide=') then
    g, n = string.gsub(s, '.*guide=', '') ; g = string.gsub(g, ',.*', '')
    gg = tonumber(g)
    if n == 1 and gg and gg == math.floor(gg) and gg >= 0 and gg <= nvt.lines then
      tex.sprint('\\def\\tmpguide{' .. g .. '}') ; s = string.gsub(s, 'guide=' .. g, '')
    end
  end
  if string.find(s, 'id=') then
    id, n = string.gsub(s, '.*id=', '') ; id = string.gsub(id, ',.*', '')
    if id ~= '' and not string.find(nvt.cid, ',' .. id .. ',') then
      if n == 1 and id ~= '' and string.len(id) <= 8 then
        s = string.gsub(s, 'id=' .. id, '')
        z = string.gsub(id, '%a', '') ; z = string.gsub(z, '%d', '')
        if z == '' and nvt.thisissubdoc == false then
          s = string.gsub(s, 'id=' .. id, '')
          texio.write_nl('Info: component id=' .. id .. ' begins on bookpage ' .. p .. '\n')
          for i = 1, #nvt.entries do
            local eid = string.gsub(nvt.entries[i], ',.*', '')
            if id == eid then nvt.entries[i] = nvt.entries[i] .. ';' .. p end
          end
        end
      end
    end
    nvt.cid = nvt.cid .. id .. ','
  end
  if string.find(s, 'class=') then
    c, n = string.gsub(s, '.*class=', '') ; c = string.gsub(c, ',.*', '')
    if c == 'legal' then
      tex.sprint('\\def\\tmplegal{1}\\def\\tmprecto{0}\\def\\tmpsingle{1}')
      tex.sprint('\\def\\tmptps{empty}\\def\\tmpguide{0}')
      s = '' -- will ignore this=T and all=A.
    else
      tex.sprint('\\def\\tmplegal{0}')
    end
    if c == 'single' then
      tex.sprint('\\def\\tmpsingle{1}') ; s = string.gsub(s, 'class=single', '')
    end
    if c == 'recto' then
      tex.sprint('\\def\\tmprecto{1}') ; s = string.gsub(s, 'class=recto', '')
    end
    if c == 'singlerecto' then
      tex.sprint('\\def\\tmpsingle{1}\\def\\tmprecto{1}')
      s = string.gsub(s, 'class=singlerecto', '')
    end
  end
  if string.find(s, 'first=') then
    f, n = string.gsub(s, '.*first=', '') ; f = string.gsub(f, ',.*', '')
    if n == 1 and (f == 'obey' or f == 'empty' or f == 'plain' or f == 'drop' or f == 'force')
    then tex.sprint('\\def\\tmpfps{' .. f .. '}') ; s = string.gsub(s, 'first=' .. f, '')
    end
  end
  if string.find(s, 'rest=') then
    r, n = string.gsub(s, '.*rest=', '') ; r = string.gsub(r, ',.*', '')
    if n == 1 and (r == 'obey' or r == 'empty' or r == 'plain' or r == 'force')
    then tex.sprint('\\def\\tmprps{' .. r .. '}') ; s = string.gsub(s, 'rest=' .. r, '')
    end
  end
  s = string.gsub(s, ',', '')
  if s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
  end
end
--


-- Attribution: Code by user "topskip". Simpler than full-scale code from other packages.
-- Prevents line wrap ending on single letter. You can still manually break using \\.
-- This is mandatory in some languages, desirable in others (such as English).
nvt.prevent_single_letter = function(head)
  while head do
    if head.id == GLYPH and unicode.utf8.match(unicode.utf8.char(head.char),'%a') then
      if head.prev.id == GLUE and head.next.id == GLUE then
        local p = node.new('penalty')
        p.penalty = 10000
        node.insert_after(head,head,p)
      end
    end
    head = head.next
  end
  return true
end
luatexbase.add_to_callback("pre_linebreak_filter",nvt.prevent_single_letter,"active~")
--


-- These functions are used for inspection and re-encoding metadata:
-- Attribution: Much of this code is derived from code by Oberdiek et. al., part of LaTeX:
function nvt.mdfivexmp (s)
  s = nvt.utf8_to_byte(s)
  local h = nvt.escapehex(md5.sum(s))
  local m0108 = string.sub(h,1,8)
  local m0912 = string.sub(h,9,12)
  local m1416 = string.sub(h,14,16)
  local m1821 = string.sub(h,18,21)
  local m2332 = string.sub(h,23,32)
  tex.sprint('uuid:' .. m0108 .. '-' .. m0912 .. '-4' .. m1416 .. '-8' .. m1821 .. '-' .. m2332)
end
--
function nvt.mdfiveinfo (s)
  s = nvt.utf8_to_byte(s)
  local H = nvt.escapeHEX(md5.sum(s))
  tex.sprint('<' .. H .. '>')
end
--
function nvt.utf8_to_byte (s)
  local i = 0 ; local n = string.len(s) ; local t = {}
  while i < n do
    i = i+1
    local a = string.byte(s,i)
    if a < 128 then
      table.insert(t,string.char(a))
    else
      if a >= 192 and i < n then
        i = i+1
        local b = string.byte(s,i)
        if b < 128 or b >= 192 then
          i = i-1
        elseif a == 194 then
        table.insert(t,string.char(b))
        elseif a == 195 then
          table.insert(t,string.char(b+64))
        end
      end
    end
  end
  return table.concat(t)
end
--
function nvt.escapehex (s)
  local e = string.gsub(s,'.',function(ch) return string.format("%02x",string.byte(ch)) end)
  return e
end
--
function nvt.escapeHEX (s)
  local e = string.gsub(s,".",function (ch) return string.format("%02X",string.byte(ch)) end)
  return e
end
--


-- Convert metadata to XML-compliant string, for XMP:
-- Need to use Entities.
function nvt.xmpify (s)
  local ls = utf8.len(s) ; local len = tonumber(ls)
  local c = '' ; local ci = 0 ; local cn = 0 ; local x = '' ; local i = 1
  while i <= len do
    c = unicode.utf8.sub(s,i,i) -- -----
    if c ~= '\\' then x = x .. c end
    i = i + 1
  end
  tex.sprint(x)
--  if x ~= '' then
--    tex.sprint('\\def\\tmps{\\detokenize{' .. x .. '}}')
--  else
--    tex.sprint('\\def\\tmps{}')
--  end
end
--


-- Convert metadata to octal codes, for Info dictionary:
function nvt.octify (s)
  local ls = utf8.len(s) ; local len = tonumber(ls)
  local c = '' ; local ci = 0 ; local cn = 0 ; local oct = '' ; local i = 1
  while i <= len do
    c = unicode.utf8.sub(s,i,i) -- -----
    if c ~= '\\' then
      cp = utf8.codepoint(c) --
      cpn = tonumber(cp)
      cn = string.format('%o',cpn)
      oct = oct .. '\\' .. cn
    end
    i = i+1
  end
  if oct ~= '' then
    tex.sprint('\\def\\tmps{\\detokenize{' .. oct .. '}}')
  else
    tex.sprint('\\def\\tmps{}')
  end
end
--


-- Catch LaTeX errors and warnings that may or may not use \GenericError or \GenericWarning code:
function nvt.flagbad()
  nvt.good = false
  nvt.ltxerr = nvt.ltxerr + 1
  local les = status.lasterrorstring or ''
  local lec = status.lasterrorcontext or ''
  if string.find(lec, 'c@\\') then -- Bad counter.
    texio.write_nl('\n\n' .. lec .. '\nFatal error: Bad counter.\n'
      .. 'Likely reason: You wrote {\\CounterName} instead of {CounterName}.\n\n')
    os.exit()
  end
  if string.find(les, 'Undefined control') then -- Bad macro name.
    local lecc = string.gsub(lec, '%c%s.*', '')
    texio.write_nl('\n' .. lecc .. '\nFatal error: Bad macro name. Mis-spelled?\n\n')
    os.exit()
  end
  if string.find(lec, 'inserted text') and string.find(lec, '}') then -- Unmatched braces.
    local lecc = string.gsub(lec, '.*l%.', '') ; lecc = string.gsub(lecc, '%s.*', '')
    texio.write_nl('\n\nFatal error: Missing right brace, on or before line ' .. lecc .. '.\n')
    texio.write_nl('Often, the missing brace should have appeared\n')
    texio.write_nl('many lines before its absence was detected.\n\n')
    os.exit()
  end
  if string.find(les, 'Paragraph ended before') then
    texio.write_nl('\nFatal error: Usually caused by one of these problems:')
    texio.write_nl('1. If the message says "Paragraph ended before (something) was complete",')
    texio.write_nl('   then you cannot put a paragraph break within that command.')
    texio.write_nl('   Note that "\\text@command" is internal to macros such as \\textit.')
    texio.write_nl('   Example: \\textit{1\\par 2} fails. \\textit{1}\\par\\textit{2} succeeds.')
    texio.write_nl('2. Unmatched braces. An ending brace is missing, or in the wrong place.')
    texio.write_nl('   Solution: Count the braces, and be sure that they match.')
    texio.write_nl('3. Unescaped percent symbol was interpreted as comment.')
    texio.write_nl('   Example: 30% fails. 30\\% succeeds.\n\n')
    os.exit()
  end
  if les ~= '' and les ~= 'Emergency stop' then texio.write_nl(lec .. '\n') end
end
luatexbase.add_to_callback('show_error_hook',nvt.flagbad,'catch_errors')
luatexbase.add_to_callback('show_lua_error_hook',
  function() nvt.good = false ; nvt.luaerr = true ; local lles = status.lastluaerrorstring or ''
    texio.write_nl(lles .. '\n') ; nvt.ltxerr = nvt.ltxerr + 1 end,
  'catch_luaerrors')
--


-- Flag overfull and underfull boxes:
function nvt.overunderfull (incident,detail,head,first,last)
  if incident == 'overfull' then
    nvt.good = false ; nvt.overfull = nvt.overfull + 1 
    detail = tonumber(detail) or 0 ; detail = detail/(65536*nvt.em)
    texio.write_nl('Overfull \\hbox (badness 10000) in paragraph at lines '
      .. first .. '-' .. '-' .. last)
    texio.write_nl('  ^ Problem: Overfull ' .. string.format("%.2f",detail) .. 'em, '
      .. 'input line ' .. first .. '-' .. last .. ', PDFpage ' .. tex.getcount('c@page') .. '.\n')
    -- Hat tip to David Carlisle and MarcelKrüger, tex.stackexchange.com q.757822:
    local newn = node.new'rule' ; newn.width = 600000 ; return newn
  end
  if incident == 'underfull' then
    nvt.underfull = nvt.underfull + 1 ; local stretch = ''
    if head.glue_set > 0 then
      stretch = string.format('%.1f%s',head.glue_set/1.5,'') .. 'x max, '
    end
    texio.write_nl('\nUnderfull \\hbox (badness 10000) in paragraph at lines '
      .. first .. '-' .. '-' .. last)
    texio.write_nl('  ^ Alert: Excessive stretch, ' .. stretch .. 'input line '
      .. first .. '-' .. last .. ', PDFpage ' .. tex.getcount('c@page') .. '.\n\n')
  end
end
luatexbase.add_to_callback('hpack_quality',nvt.overunderfull,'overunder_full')
--


-- Get Character Accents:
-- The TU encoding defines many macros used for accented characers, such as \'e for eacute.
-- Some of the accented characters are not available in Novelette. Without hacking TU,
-- the resulting error message would be hard to understand. This hacks TU so that when a macro
-- calls for an accented character not in Novelette, the error is clearer. 
function nvt.getcharaccent (a,c) -- accent, base character
  local d = 'unknown diacritical' ; local lc = string.len(c) ; local fd, fc, em
  if a == '"0300' then d = 'grave' end
  if a == '"0301' then d = 'acute' end
  if a == '"0302' then d = 'circumflex' end
  if a == '"0303' then d = 'tilde' end
  if a == '"0304' then d = 'macron' end
  if a == '"0306' then d = 'breve' end
  if a == '"0307' then d = 'dot above' end
  if a == '"0308' then d = 'dieresis' end
  if a == '"030A' then d = 'ring above' end
  if a == '"030B' then d = 'double acute' end
  if a == '"030C' then d = 'caron' end
  if a == '"0323' then d = 'dot below' end
  if a == '"0326' then d = 'comma below' end
  if a == '"0327' then d = 'cedilla' end
  if a == '"0328' then d = 'ogonek' end
  if lc == 0 then
    if d == 'tilde' then tex.sprint('\\def\\tmpreturn{2}')
    elseif d == 'circumflex' then tex.sprint('\\def\\tmpreturn{3}')
    else
      em = 'Only diacriticals \\~{} and \\^{} allow empty braces.'
      tex.sprint('\\def\\tmpem{' .. em .. '}\\def\\tmpreturn{0}') ; nvt.good = false
      if not string.find(nvt.nodialist, 'allow empty') then
        nvt.nodialist = nvt.nodialist .. '  ' .. em .. '\n'
      end
    end
  elseif lc == 1 then
    fd = string.find('grave',d) or string.find('acute',d)
    fd = fd or string.find('circumflex',d) or string.find('dieresis',d)
    fc = string.find('AEIOUWYaeiouwy',c)
    if fd and fc then
      if ((d == 'ring above') and string.find('Aa',c))
        or ((d == 'cedilla') and string.find('Cc',c))
        or ((d == 'tilde') and string.find('ANOano',c))
        or ((d == 'macron') and string.find('AEIOUaeiou',c))
      then
        tex.sprint('\\def\\tmpreturn{1}')
      else
        em = 'No ' .. c .. ' with ' .. d .. ' diacritical.'
        tex.sprint('\\def\\tmpem{' .. em .. '}\\def\\tmpreturn{0}') ; nvt.good = false
      end
    end
    if (d == 'acute') and string.find('Jj',c) then
      em = "No \\'J or \\'j."
      tex.sprint('\\def\\tmpem{' .. em .. '}\\def\\tmpreturn{0}') ; nvt.good = false
      if not string.find(nvt.nodialist, 'Maybe use') then
        nvt.nodialist = nvt.nodialist .. '  ' .. em .. ' Maybe use \\IJacute or \\ijacute.\n'
      end
    else
      em = "Unavailable character combination: " .. d .. " " .. c
      tex.sprint('\\def\\tmpem{' .. em .. '}\\def\\tmpreturn{0}') ; nvt.good = false
      em = "Bad character combination(s) of form \\dX, diacritical d, base character X."
      if not string.find(nvt.nodialist, 'character combination') then
        nvt.nodialist = nvt.nodialist .. '  ' .. em .. '\n'
      end
    end
  end
end
--


-- Parse \title, \author, \subtitle, \version:
-- Parentheses () have special meaning in PDF, similar to braces {} in LaTeX. If your metadata
-- contains unmatched parentheses, big problem. These enforce matched parentheses, if any used.
function nvt.parsetitle(s)
  if nvt.didtitle == true then
    tex.sprint('\\def\\tmpreturn{-1}') ; nvt.good = false
  else
    nvt.didtitle = true  ----- use unicode.utf8.sub(x,y,z)
    local sp = string.gsub(s, '[^%(%)]', '') ; sp = string.gsub(sp, '%(%)', '') ----- utf8
    if string.len(sp) > 0 then
      tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
    else
      s = string.gsub(s, '^ ', '') ; s = string.gsub(s, ' $', '')
      s = string.gsub(s, '\\', ' ') ; s = string.gsub(s, '  ', ' ')
      nvt.title = s ; tex.sprint('\\def\\tmptitle{' .. s .. '}')
    end
  end
end
--
function nvt.parsesubtitle(s)
  if nvt.didsubtitle == true then
    tex.sprint('\\def\\tmpreturn{-1}') ; nvt.good = false
  else
    nvt.didsubtitle = true  ----- use unicode.utf8.sub(x,y,z)
    local sp = string.gsub(s, '[^%(%)]', '') ; sp = string.gsub(sp, '%(%)', '')
    if string.len(sp) > 0 then
      tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
    else
      s = string.gsub(s, '^ ', '') ; s = string.gsub(s, ' $', '')
      s = string.gsub(s, '\\', ' ') ; s = string.gsub(s, '  ', ' ')
      nvt.subtitle = s ; tex.sprint('\\def\\tmpsubtitle{' .. s .. '}')
    end
  end
end
--
function nvt.parseauthor(s)
  if nvt.didauthor == true then
    tex.sprint('\\def\\tmpreturn{-1}') ; nvt.good = false
  else
    nvt.didauthor = true  ----- use unicode.utf8.sub(x,y,z)
    local sp = string.gsub(s, '[^%(%)]', '') ; sp = string.gsub(sp, '%(%)', '')
    if string.len(sp) > 0 then
      tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
    else
      s = string.gsub(s, '^ ', '') ; s = string.gsub(s, ' $', '')
      s = string.gsub(s, '\\', ' ') ; s = string.gsub(s, '  ', ' ')
      nvt.author = s ; tex.sprint('\\def\\tmpauthor{' .. s .. '}')
    end
  end
end
--
function nvt.parseversion(s)
  if nvt.didversion == true then
    tex.sprint('\\def\\tmpreturn{-1}') -- but still good -----
  else
    nvt.didversion = true  ----- use unicode.utf8.sub(x,y,z)
    local sp = string.gsub(s, '[^%(%)]', '') ; sp = string.gsub(sp, '%(%)', '')
    if string.len(sp) > 0 then
      tex.sprint('\\def\\tmpreturn{0}') ; nvt.good = false
    else
      s = string.gsub(s, '^ ', '') ; s = string.gsub(s, ' $', '')
      s = string.gsub(s, '\\', ' ') ; s = string.gsub(s, '  ', ' ')
      nvt.version = s ; tex.sprint('\\def\\tmpversion{' .. s .. '}')
    end
  end
end
--


-- Parse \docdate:
-- The docdate format is yyyy/mm/dd but the range of numbers is not checked. This changes
-- the string from your easy-to-read setting, to the string format used within PDF.
function nvt.parsedocdate (s)
  if nvt.diddocdate == true then
    tex.sprint('\\def\\tmpreturn{-1}') -- but still good
  else
    nvt.diddocdate = true
    s = string.gsub(s,' ','')
    if s == '' then
      tex.sprint('\\def\\tmpreturn{1}\\def\\tmpdocdate{}')
    else
      local z = string.gsub(s, '^%d%d%d%d/%d%d/%d%d$','')
      if z == '' then
        s = string.gsub(s,'/','')
        nvt.docdate = 'D:' .. str .. "000001Z"
        tex.sprint('\\def\\tmpreturn{1}\\def\\tmpdocdate{' .. nvt.docdate .. '}')
      else
        nvt.good = false
        nvt.docdate = nvt.now
        tex.sprint('\\def\\tmpdocdate{}')
        tex.sprint('\\def\\tmpreturn{0}')
      end
    end
  end
end
--


-- Parse \trimsize setting:
-- Lua calculates and records in Tex pt, converted to Postscript (bp) by LaTEX.
function nvt.trimsize (s)
  if nvt.didtrimsize == true then
    tex.sprint('\\def\\tmpreturn{-1}') ; nvt.good = false
  else
    nvt.didtrimsize = true
    nvt.trimtext = s
    s = s .. ',' ; s = string.gsub(s, ' ' ,'')
    local n, m, w, h, wd, ht ; local ok = true
    if s == '' then
      if nvt.imageclass == true then
        s = 'width=3.5in,height=5.75in,'
      else
        s = 'width=5.5in,height=8.5in,'
      end
    end
    w, n = string.gsub(s, '.*width=', '') ; w = string.gsub(w, ',.*', '')
    h, m = string.gsub(s, '.*height=', '') ; h = string.gsub(h, ',.*', '')
    if n ~= 1 or m ~= 1 then ok = false end
    if ok == true then
      wd, n = string.gsub(w, 'in$', '') ; ht, m = string.gsub(h, 'in$', '')
      if n == 1 and m == 1 then
        wd = tonumber(wd) ; ht = tonumber(ht)
        if not wd or not ht then
          ok = false
        else
          if wd < 5 or wd > 6 or ht < 7.7 or ht > 9.3 or wd > (ht - 2) then
            if nvt.imageclass == true then
              if wd < 3.5 or ht < 5.75 then ok = false end
            else
              ok = false
            end
          end
          tex.sprint('\\def\\tmpmetric{0}')
          s = string.gsub(s, 'width=' .. wd .. 'in', '')
          nvt.trimwidth = nvt.inch * wd ; nvt.trimheight = nvt.inch * ht
          tex.sprint('\\def\\tmptw{' .. nvt.trimwidth .. '}')
          s = string.gsub(s, 'height=' .. ht .. 'in', '')
          tex.sprint('\\def\\tmpth{' .. nvt.trimheight .. '}')
        end
      else
        wd, n = string.gsub(w, 'mm$', '') ; ht, m = string.gsub(h, 'mm$', '')
        if n == 1 and m == 1 then
          wd = tonumber(wd) ; ht = tonumber(ht) ; nvt.metric = 1
          if not wd or not ht then
            ok = false
          else
            if wd < 126 or wd > 157 or ht < 197 or ht > 235 or wd > (ht - 68) then
              if nvt.imageclass == true then
                if wd < 88 or ht < 146 then ok = false end
              else
                ok = false
              end
            end
          end
          tex.sprint('\\def\\tmpmetric{1}')
          s = string.gsub(s, 'width=' .. wd .. 'mm', '')
          nvt.trimwidth = nvt.mm * wd ; nvt.trimheight = nvt.mm * ht
          tex.sprint('\\def\\tmptw{' .. nvt.trimwidth .. '}')
          s = string.gsub(s, 'height=' .. ht .. 'mm', '')
          tex.sprint('\\def\\tmpth{' .. nvt.trimheight .. '}')
        else
          ok = false
        end
      end
    end
    s = string.gsub(s, ',', '')
    if s ~= '' or ok == false then
      nvt.good = false ; tex.sprint('\\def\\tmpreturn{0}')
    else
      tex.sprint('\\def\\tmpreturn{1}')
    end
  end
end
--


-- Parse \layout setting:
function nvt.layout (s)
  if nvt.didlayout == true then
    tex.sprint('\\def\\tmpreturn{-1}') ; nvt.good = false
  else
    nvt.didlayout = true
    s = s .. ',' ; s = string.gsub(s, ' ' ,'') ; s = string.gsub(s, 'lines=', 'line=')
    s = string.gsub(s, '"', '')
    local p, l, n, g, c ; local ok = true
    tex.sprint('\\begingroup\\makeatletter')
    if string.find(s, 'pagestyle=') then
      p, n = string.gsub(s, '.*pagestyle=', '') ; p = string.gsub(p, ',.*', '')
      if n == 1 and string.find(':none:plain:center:margin:marcen:split:', ':' .. p .. ':') then
        tex.sprint('\\gdef\\nvt@pagestyle{' .. p .. '}') ; nvt.pagestyle = p
        s = string.gsub(s, 'pagestyle=' .. p, '')
        if p == 'none' then nvt.header = false ; nvt.footer = false
        elseif p == 'plain' then nvt.header = false ; nvt.footer = true
        elseif p == 'split' then nvt.header = true ; nvt.footer = true
        else nvt.header = true ; nvt.footer = false
        end
      end
    end
    if string.find(s, 'line=') then
      l, n = string.gsub(s, '.*line=', '') ; l = string.gsub(l, ',.*', '') ; l = tonumber(l)
      if n == 1 and l and l >= 26 and l <= 35 and math.floor(l) == l then
        nvt.lines = l ; tex.sprint('\\gdef\\nvt@lines{' .. l .. '}')
        s = string.gsub(s, 'line=' .. l, '')
      end
    end
    if string.find(s, 'glue=') then
      g, n = string.gsub(s, '.*glue=', '') ; g = string.gsub(g, ',.*', '')
      if n == 1 then
        if g == 'wide' or g == 'normal' then s = string.gsub(s, 'glue=' .. g, '') end
        if g == 'wide' then nvt.moreglue = true ; tex.sprint('\\global\\nvt@moregluetrue') end
      end
    end
    if string.find(s, 'cpl=') then
      c, n = string.gsub(s, '.*cpl=', '') ; c = string.gsub(c, ',.*', '')
      if n == 1 then
        c = tonumber(c)
        if c and c >= 62 and c <= 70 then
          nvt.charperline = c ; tex.sprint('\\gdef\\nvt@charperline{' .. c .. '}')
          s = string.gsub(s, 'cpl=' .. c, '')
        end
      end
    end
    s = string.gsub(s, ',', '')
    tex.sprint('\\endgroup')
  end
  if s ~= '' or ok == false then
    nvt.good = false ; tex.sprint('\\def\\tmpreturn{0}')
  else
    tex.sprint('\\def\\tmpreturn{1}')
  end
end
--


-- Parse \pdfx setting:
function nvt.pdfx (s)
  if nvt.didpdfx == true then
    tex.sprint('\\def\\tmpreturn{-1}') ; nvt.good = false
  else
    nvt.didpdfx = true
    s = string.gsub(s, ' ', '') ; s = string.gsub(s, ',' ,'')
    tex.sprint('\\begingroup\\makeatletter')
    if nvt.lang == 'usenglishmax' or nvt.lang == 'en' then
      nvt.oi = 'swop'
    else
      nvt.oi = 'fogra'
    end
    if string.find(s, 'swop') then nvt.oi = 'swop' ; s = string.gsub(s, 'swop', '')
    elseif string.find(s, 'fogra') then nvt.oi = 'fogra' ; s = string.gsub(s, 'fogra' ,'')
    elseif string.find(s, 'off') then
      nvt.dopdfx = false ; nvt.oi = '' ; s = string.gsub(s, 'off', '')
    end
    if s == '' then tex.sprint('\\gdef\\nvt@oi{' .. nvt.oi .. '}') end
    tex.sprint('\\endgroup')
  end
  if s == '' then
    tex.sprint('\\def\\tmpreturn{1}')
  else
    tex.sprint('\\def\\tmpreturn{0}') ; nvt.dopdfx = false ; nvt.good = false
  end
end
--


-- Parse \lang setting:
nvt.language = function (s)
  if nvt.didlang == true then
    tex.sprint('\\def\\tmreturn{-1}') ; nvt.good = false
  else
    nvt.didlang = true
    s = string.gsub(s, ' ', '') ; s = string.gsub(s, '%-', '')
    local ok = false ; local k = 1
    s = string.lower(s)
    if string.find(s, '^enuk') or string.find('engb') then nvt.lang = 'british' ; ok = true end
    if s == 'enus' then nvt.lang = 'usenglishmax' ; ok = true end
    if string.find(s, '^de') then nvt.lang = 'ngerman' ; ok = true end
    if s == 'dech' then nvt.lang = 'swissgerman' ; ok = true end
    if string.find(s, '^nn') then nvt.lang = 'nynorsk' ; ok = true end
    if string.find(s, '^no') or string.find(s, '^nb') then nvt.lang = bokmal ; ok = true end
    if string.find(s, '^fr') then nvt.lang = 'french' ; ok = true end
    if string.find(s, '^pt') then nvt.lang = 'portuguese' ; ok = true end
    if string.find(s, '^ca') then nvt.lang = 'catalan' ; ok = true end
    if string.find(s, '^es') then nvt.lang = 'spanish' ; ok = true end
    if string.find(s, '^it') then nvt.lang = 'italian' ; ok = true end
    if string.find(s, '^nl') then nvt.lang = 'dutch' ; ok = true end
    if string.find(s, '^sv') then nvt.lang = 'swedish' ; ok = true end
    if string.find(s, '^da') then nvt.lang = 'danish' ; ok = true end --
    if string.find(s, '^fi') then nvt.lang = 'finnish' ; ok = true end --
    if string.find(s, '^eu') then nvt.lang = 'basque' ; ok = true end --
    if string.find(s, '^ga') then nvt.lang = 'irish' ; ok = true end -- gaelic
    if string.find(s, '^cy') then nvt.lang = 'welsh' ; ok = true end --
    if string.find(s, '^is') then nvt.lang = 'icelandic' ; ok = true end --
    if string.find(s, '^gd') then nvt.lang = 'scottish' ; ok = true end -- gaelic
    if string.find(s, '^la') then nvt.lang = 'latin' ; ok = true end --
    if s == 'en' then
      nvt.lang = 'english' ; ok = true ; k = 3
    end
    if s == 'xx' then
      nvt.lang = 'english' ; ok = true ; k = 2
      tex.sprint('\\hyphenpenalty 10000\\relax\\exhyphenpenalty 10000\\relax')
      nvt.nohyphens = true
    end
  end
  if ok == true then
    tex.sprint('\\def\\tmplang{' .. nvt.lang .. '}\\def\\tmpreturn{' .. k .. '}')
  else
    nvt.lang = 'english' ; nvt.good = false ; tex.sprint('\\def\\tmpreturn{0}')
  end
end
--


-- Parse \enable setting(s), which may be used more than once, with cumulative effect:
function nvt.enable (s)
  local g = 0 ; local e = 0
  s = s .. ',' ; s = string.gsub(s,' ','')
  if string.find(s,'britq,') then
    tex.sprint('\\def\\tmpbritq{1}') ; s=string.gsub(s,'britq','')
  end
  if string.find(s,'xmp,') then
    tex.sprint('\\def\\tmpxmp{1}') ; s=string.gsub(s,'xmp','')
  end
  if string.find(s,'guide=') then
    g = string.gsub(s, '.*guide=', '') ; g = string.gsub(g, ',.*', '')
    if g ~= '' and g ~= 'last' then
      g = tonumber(g)
      if g and g >= 1 and g == math.floor(g) then
        tex.sprint('\\def\\tmphasguide{1}') ; tex.sprint('\\def\\tmpguideline{' .. g .. '}')
        nvt.guide = g ; s = string.gsub(s, 'guide=' .. g, '')
      end
    end
    if g == 'last' then
      tex.sprint('\\def\\tmphasguide{1}') ; tex.sprint('\\def\\tmpguideline{0}')
      s = string.gsub(s, 'guide=last', '')
    end
  end
  s = string.gsub(s, ',', '')
  if s ~= '' or e > 1 then
    nvt.good = false ; tex.sprint('\\def\\tmpreturn{0}')
  else
    tex.sprint('\\def\\tmpreturn{1}')
  end
end
--


-- Parse disable setting(s), which may be used more than once, for cumulative effect:
function nvt.disable (s)
  s = s .. ',' ; s = string.gsub(s, ' ', '')
  if string.find(s,'renumber,') then
    tex.sprint('\\def\\tmpnorenumber{1}') ; s = string.gsub(s, 'renumber', '')
  end
  if string.find(s, 'pageflip,') then
    nvt.nopageflip = true ; tex.sprint('\\def\\tmpnopageflip{1}')
    s = string.gsub(s, 'pageflip', '')
  end
  if string.find(s,'autodeco,') then
    tex.sprint('\\def\\tmpnoautodeco{1}') ; s = string.gsub(s, 'autodeco', '')
  end
  if string.find(s,'metasub,') then
    tex.sprint('\\def\\tmpnometasub{1}') ; s=string.gsub(s,'metasub','')
  end
  s = string.gsub(s, 'guides,', 'guide,')
  if string.find(s,'guide,') then
    tex.sprint('\\def\\tmpnoguide{1}') ; s=string.gsub(s,'guide','')
  end
  s=string.gsub(s, ',', '')
  if s ~= '' then
    nvt.good = false ; tex.sprint('\\def\\tmpreturn{0}')
  else
    tex.sprint('\\def\\tmpreturn{1}')
  end
end
--


-- Parse \examine setting: ----- nvt.didexamine ?
nvt.examine = function (s)
  s = string.gsub(s, ' ', '')
  if s == '1' then tex.sprint('\\def\\tmpex{1}') ; nvt.doexamine = true
  elseif s == '0' then tex.sprint('\\def\\tmpex{0}')
  else tex.sprint('\\def\\tmpreturn{0}')
  end
end
--


-- Main font size and side margins are not settings. They are calculated from other settings:
function nvt.calculatehorizontal ()
  if nvt.imageclass == true then
    nvt.minmargin = 0 ; nvt.glue = 0 ; nvt.moreglue = false
    nvt.header = false ; nvt.footer = false
  else
    if nvt.metric == 1 then
      nvt.minmargin = 13*nvt.mm
      if nvt.trimwidth < 139.7*nvt.mm then nvt.minmargin = 10*nvt.mm end
      nvt.glue = 3.2*nvt.mm ; if nvt.moreglue == true then nvt.glue = 6.4*nvt.mm end
    else
      nvt.minmargin = 0.5*nvt.inch
      if nvt.trimwidth < 5.5*nvt.inch then nvt.minmargin = 0.375*nvt.inch end
      nvt.glue = 0.125*nvt.inch ; if nvt.moreglue == true then nvt.glue = 0.25*nvt.inch end
    end
  end
  local maxtextwidth = nvt.trimwidth - (2*nvt.minmargin) - nvt.glue
  nvt.textwidth = maxtextwidth
  nvt.em = nvt.textwidth / (nvt.charperline*0.386) -- Try em based on textwidth and char/line.
  if nvt.em > 12.05 then -- If necessary, limit em, and adjust textwidth.
    nvt.em = 12.05 ; nvt.textwidth = nvt.em*nvt.charperline*0.386
  end
  if nvt.currentmode == 'draft' and nvt.nopageflip == true then -- Split glue strip.
    nvt.evensidemargin = 0.5*(nvt.trimwidth-nvt.textwidth)
    nvt.oddsidemargin = 0.5*(nvt.trimwidth-nvt.textwidth)
  elseif nvt.imageclass == true then -- Split glue strip.
    nvt.evensidemargin = 0.5*(nvt.trimwidth-nvt.textwidth)
    nvt.oddsidemargin = 0.5*(nvt.trimwidth-nvt.textwidth)
  else -- Glue strip alternates, as in print.
    nvt.evensidemargin = 0.5*(nvt.trimwidth-nvt.textwidth-nvt.glue)
    nvt.oddsidemargin = 0.5*(nvt.trimwidth-nvt.textwidth+nvt.glue)
  end
end
--


-- Normal baselineskip and top/bottom margins are not settings. They are calculated:
function nvt.calculatevertical ()
  local maxprintheight = nvt.trimheight - (2 * nvt.minmargin) -----
  local minbaselineskip = 1.2 * nvt.em
  local linetotal = nvt.lines + .3
  if nvt.header == true then linetotal = linetotal + 1.7 end -----
  if nvt.footer == true then linetotal = linetotal + 2 end -----
  nvt.bls = maxprintheight/linetotal
  if nvt.bls < minbaselineskip then -- Adjust em, textwidth, and bls.
    local tweak = nvt.bls/minbaselineskip
    nvt.em = tweak * nvt.em
    nvt.textwidth = tweak * nvt.textwidth
    nvt.bls = 1.2 * nvt.em
    nvt.evensidemargin = 0.5 * (nvt.trimwidth - nvt.textwidth - nvt.glue)
    nvt.oddsidemargin = 0.5 * (nvt.trimwidth - nvt.textwidth + nvt.glue)
  end
  if (nvt.bls/nvt.em) > 1.4 then -- Adjust bls and topmargin.
    local excess = 0.5 *(linetotal * (nvt.bls - 1.4*nvt.em))
    nvt.bls = 1.4*nvt.em ; nvt.topmargin = nvt.minmargin + excess
  else
    nvt.topmargin = nvt.minmargin
  end
  nvt.linegap = 0.3*nvt.bls - 0.23*nvt.em
  tex.sprint('\\def\\tmplinegap{' .. nvt.linegap .. 'pt}')
  tex.sprint('\\def\\tmpfontem{' .. nvt.em .. 'pt}')
  tex.sprint('\\def\\tmpbls{' .. nvt.bls .. 'pt}')
  tex.sprint('\\def\\tmptextwd{' .. nvt.textwidth .. 'pt}')
  tex.sprint('\\def\\tmpesm{' .. nvt.evensidemargin .. 'pt}')
  tex.sprint('\\def\\tmposm{' .. nvt.oddsidemargin .. 'pt}')
  tex.sprint('\\def\\tmpmm{' .. nvt.minmargin .. 'pt}')
  tex.sprint('\\def\\tmpglue{' .. nvt.glue .. 'pt}')
--  if nvt.header == true then
--    nvt.topmargin = nvt.minmargin
--  else
--    nvt.topmargin = nvt.minmargin - 0.3*nvt.bls
--  end
  tex.sprint('\\def\\tmptopm{' .. nvt.topmargin .. 'pt}')
end
--


-- Finalize, with wrapup message to Terminal:
nvt.finalize = function (s)
  local nblank = tonumber(s) or 0 ; nblank = nblank - 1
  if nvt.good == false then
    tex.sprint('\\def\\tmpmode{bad}') ; nvt.currentmode = 'draft' ; s = 0
  end
  tex.sprint('\\def\\tmpmode{' .. nvt.currentmode .. '}')
  -- toc info:
  local tocok = true
  for i = 1, #nvt.entries do
    local id, ep, bp
    id = string.gsub(nvt.entries[i], ',.*', '')
    ep = string.gsub(nvt.entries[i], '.*,', '') ; ep = string.gsub(ep, ';.*', '')
    if ep == '' then ep = '0' end
    if string.find(nvt.entries[i], ';') then
      bp = string.gsub(nvt.entries[i], '.*;', '') ; if bp == '' then bp = 'unknown' end
    else
      bp = 'unknown'
    end
    if nvt.thisissubdoc == false then
      if string.find(id, '<') then
        nvt.badentrylist = nvt.badentrylist .. id .. '\n'
      else
        if ep ~= bp then
          if nvt.startmode ~= 'draft' or ep ~= '0' then
            tocok = false ; if nvt.currentmode ~= 'bad' then nvt.currentmode = 'draft' end
            nvt.badentrylist = nvt.badentrylist .. 'entryid=' .. id .. ', tocpage=' .. ep
              .. ', bookpage=' .. bp .. '\n'
          end
        end
      end
    else
      s = 0
    end
  end
  if tocok == false then -----
    local wm = "One or more component page disagrees with table of contents."
    nvt.addwarn(wm, 'end') -----
    tex.sprint('\\begingroup\\makeatletter\\nvt@warn{' .. wm .. '}\\endgroup')
  end
  --
  if nvt.endpdf ~= 0 then
    local sres2 = nblank%2 ; local sres4 = nblank%4
    if nvt.endpdf == 1 and sres2 == 0 then tex.sprint('\\def\\tmpblank{1}') end
    if nvt.endpdf == 2 then
      if sres2 == 0 then tex.sprint('\\def\\tmpblank{2}') end
      if sres2 == 1 then tex.sprint('\\def\\tmpblank{1}') end
    end 
    if nvt.endpdf == 3 then
      if sres4 == 0 then tex.sprint('\\def\\tmpblank{3}') end
      if sres4 == 1 then tex.sprint('\\def\\tmpblank{2}') end
      if sres4 == 2 then tex.sprint('\\def\\tmpblank{1}') end
    end
    if nvt.endpdf == 4 then
      if sres4 == 0 then tex.sprint('\\def\\tmpblank{4}') end
      if sres4 == 1 then tex.sprint('\\def\\tmpblank{3}') end
      if sres4 == 2 then tex.sprint('\\def\\tmpblank{2}') end
      if sres4 == 3 then tex.sprint('\\def\\tmpblank{1}') end
    end
  end
  --
  luatexbase.add_to_callback('wrapup_run', function ()
  if nvt.currentmode == 'final' and nvt.imageclass == true then
    table.insert(nvt.sumbuffer, 'CONTINUE_IMAGECLASS\n')
  end
  table.insert(nvt.sumbuffer, 'File: ' .. tex.jobname .. '.tex. Compiled ' .. nvt.now .. '\n')
  table.insert(nvt.sumbuffer, 'Title: ' .. nvt.title .. '\n')
  table.insert(nvt.sumbuffer, 'Subtitle: ' .. nvt.subtitle .. '\n')
  table.insert(nvt.sumbuffer, 'Author: ' .. nvt.author .. '\n')
  table.insert(nvt.sumbuffer, 'Docdate: ' .. nvt.docdate .. '\n')
  table.insert(nvt.sumbuffer, 'Version: ' .. nvt.version .. '\n')
  if nvt.currentmode == 'final' then
    table.insert(nvt.sumbuffer, 'Total page count (including blanks, if any): '
      .. tex.count[0] .. '\n')
  end
  if nvt.currentmode == nvt.startmode then
    table.insert(nvt.sumbuffer, 'Mode: ' .. nvt.currentmode .. '\n')
  else
    table.insert(nvt.sumbuffer, 'Mode: ' .. nvt.currentmode .. '\n'
      .. '  Requested mode ' .. nvt.startmode .. '. Denied due to error/warning/overfull.\n')
  end
  table.insert(nvt.sumbuffer, 'Trim Size: ' .. nvt.trimtext .. '\n')
  local l = 'lines=' .. nvt.lines .. ', pagestyle=' .. nvt.pagestyle
  if nvt.moreglue == true then l = l .. ', glue=wide,' else l = l .. ', glue=normal' end
  l = l .. ', cpl=' .. nvt.charperline
  table.insert(nvt.sumbuffer, 'Layout: ' .. l .. '\n')
  local f = 'Font: em=' .. string.format("%.2f", nvt.em) .. 'pt, baselineskip='
    .. string.format("%.2f", nvt.bls) .. 'pt, ratio baselineskip/em='
    .. string.format("%.2f", nvt.bls/nvt.em) .. '\n'
  table.insert(nvt.sumbuffer, f)
  local twin, emin, blin
  twin = nvt.textwidth/nvt.inch ; emin = nvt.em/nvt.inch ; blin = nvt.bls/nvt.inch
  emin = emin + blin
  table.insert(nvt.sumbuffer, 'Maximum sizes for \\image:\n'
    .. '  Width 3.5in within \\scene or \\styleN, else '
    .. string.format("%.4f", twin) .. 'in as paragraph.\n'
    .. '  Height 0.24in within \\scene, else\n'
    .. '    ' .. string.format("%.4f", emin) .. 'in when [lines=2], plus '
    .. string.format("%.4f", blin) .. 'in for each additional line.\n')
  local outm, outmt, glus, glu
  if nvt.metric == 1 then
    outm = nvt.evensidemargin/nvt.mm
    outmt = string.format("%.2f", outm) .. 'mm'
    glus = nvt.glue/nvt.mm
    glu = string.format("%.2f", glus) .. 'mm'
  else
    outm = nvt.evensidemargin/nvt.inch
    outmt = string.format("%.3f", outm) .. 'in'
    glus = nvt.glue/nvt.inch
    glu = string.format("%.3f", glus) .. 'in'
  end
  table.insert(nvt.sumbuffer, 'Margins: at least ' .. outmt .. ', plus '
    .. glu .. ' spine glue strip.\n')
  if nvt.nohyphens == true then
    table.insert(nvt.sumbuffer, 'Hyphenation: disabled by \\lang{xx} choice.\n')
  else
    if nvt.lang == 'en' then
      table.insert(nvt.sumbuffer, 'Hyphenation: en (For English, prefer en-US or en-UK.)\n')
    else
      table.insert(nvt.sumbuffer, 'Hyphenation language: ' .. nvt.lang .. '\n')
    end
  end
  if nvt.doexamine == true then
    if nvt.startmode == 'draft' then
      if nvt.pagelist == '' then
        table.insert(nvt.sumbuffer, 'Examined document for typo flaws. Found none. Amazing!\n')
      else
        table.insert(nvt.sumbuffer, 'Examined document for typo flaws. Found some.\n'
          .. '  See file ' .. tex.jobname .. '.typo for details.\n'
          .. '  Flaws are not errors. They are places where typesetting is poor.\n'
          .. '  They may be minor, or important. Fix them or not. Your decision.\n')
      end
    else
      table.insert(nvt.sumbuffer, 'Did not examine typo flaws; requested mode is not draft.\n')
    end
  else
    table.insert(nvt.sumbuffer, 'Did not examine document for typo flaws.\n')
  end
  if nvt.good == false then
    table.insert(nvt.sumbuffer, 'EEEEEEK !!! One or more problems, forced bad draft mode.\n')
  end
  if nvt.thisissubdoc == true then
    table.insert(nvt.sumbuffer, 'Compiled subdoc, so mode cannot be preview or final.\n')
  end
  texio.write_nl('\n\n********************************** '
    .. 'SUMMARY **********************************\n')
  for i = 1, #nvt.sumbuffer do
    texio.write_nl(nvt.sumbuffer[i])
  end
  if nvt.good == false then
    texio.write_nl('See file ' .. tex.jobname .. '.sum for details.\n')
  else
    if nvt.currentmode == 'final' then
      msg = 'Passed final mode inspection. Excellent!\n'
    elseif nvt.currentmode == 'preview' then
      msg = 'Passed preview mode inspection. Eligible for final mode.\n'
    elseif nvt.startmode == 'draft' and nvt.thisissubdoc == false then
      msg = 'Draft mode result OK. Did not perform image inspection.\n'
    end
    if msg and msg ~= '' then
      texio.write_nl(msg) ; table.insert(nvt.sumbuffer, msg)
    end
    texio.write_nl('This summary is saved in file ' .. tex.jobname .. '.sum.\n')
  end
  texio.write_nl('******************************** '
    .. 'END SUMMARY ********************************\n\n')
  if nvt.overfull > 0 then
    table.insert(nvt.warnlist, 'Found ' .. nvt.overfull .. ' overfull line(s) '
      .. 'extending into margin.\n')
  end
  if nvt.qq > 0 then
    table.insert(nvt.warnlist, 'Found ' .. nvt.qq .. ' printable " character(s). '
      .. 'Edit to left/right curly, or \\real{"}.\n')
  end
  if nvt.todo > 0 then
    table.insert(nvt.warnlist, 'Found ' .. nvt.todo .. ' \\todo symbol(s).\n')
  end
  if nvt.misslist ~= '' then
    table.insert(nvt.warnlist, 'Missing character(s), not in fonts. List by Unicode:\n'
       .. '  ' .. nvt.misslist .. '\n')
  end
  if nvt.nodialist ~= '' then
    table.insert(nvt.warnlist, 'Bad character composition using diacritical macro:\n'
       ..  nvt.nodialist .. '\n')
  end
  if (nvt.startmode == 'preview' or nvt.startmode == 'final') and nvt.didyada == true then
    table.insert(nvt.warnlist, 'Cannot use \\yada in preview or final mode.\n')
  end
----- more problems
  if nvt.ltxerr > 0 then
    table.insert(nvt.sumbuffer, '\n! LuaLaTeX issued ' .. nvt.ltxerr .. ' error(s).\n')
  end
  if nvt.ltxwarn > 0 then
    table.insert(nvt.sumbuffer, '\n! LuaLaTeX issued ' .. nvt.ltxwarn .. ' warning(s).\n')
  end
  if #nvt.errlist > 0 then
    table.insert(nvt.sumbuffer, '\n! Novelette issued these error(s):\n')
    for i = 1, #nvt.errlist do
      table.insert(nvt.sumbuffer, nvt.errlist[i] .. '\n')
    end
  end
  if #nvt.warnlist > 0 then
    table.insert(nvt.sumbuffer, '\n! Novelette issued these warning(s):\n')
    for i = 1, #nvt.warnlist do
      table.insert(nvt.sumbuffer, nvt.warnlist[i] .. '\n')
    end
  end
  local alertlist = ''
  if nvt.em < 11.04 then
    alertlist = alertlist .. 'Small font size. Try bigger trimsize, or fewer lines.\n'
  elseif nvt.em <= 11.6 and nvt.pagestyle == 'split' then
    alertlist = alertlist .. 'Crowded layout. Will look better if pagestyle is not split.\n'
  end
  if nvt.underfull > 0 then
    alertlist = alertlist .. 'Found ' .. nvt.underfull .. ' line(s) with excessive stretch. '
      .. 'If not intentional, edit text.\n'
  end
  if alertlist ~= '' then
    alertlist = '\nAlerts that may be fixed or ignored:\n' .. alertlist .. '\n'
    table.insert(nvt.sumbuffer, alertlist)
  end
----- more alerts
  if nvt.thisissubdoc == true then
    table.insert(nvt.sumbuffer,
      '\n\nTable of contents (if used) is not checked when compiling subdoc.\n')
  else
    if nvt.badentrylist ~= '' then
      table.insert(nvt.sumbuffer, '\n\n! Bad table of contents entries, or wrong pages:\n')
      table.insert(nvt.sumbuffer, nvt.badentrylist)
    end
  end
  table.insert(nvt.sumbuffer, '\n\n')
-- need to flag if mismatch, earlier than wrapup
  local fileout = './' .. tex.jobname .. '.sum'
  local out = io.open(fileout,"w+")
  for i = 1, #nvt.sumbuffer do
    out:write(nvt.sumbuffer[i])
  end
  io.close(out)
   end, 'nvt_wrapup')
end
--



-- End of file 'novelette-luasupport.lua'.
