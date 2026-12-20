/* graph-view.js: an interactive map of a directed graph. No libraries.

   The viewer behind the concept map (concept-map.js) and any other map of
   things and arrows between them. It knows nothing about what the things
   are: a page's own script, the "adapter", calls

     GraphView.create(root, spec)

   with the nodes and arrows and everything particular to them (their shapes
   and labels, the layouts, what lights up, what the card says; see SPEC
   below), and the viewer does the rest:

   • Layout: a force simulation. Nodes repel each other, arrows pull their
     ends together, and each node is drawn toward its home (n.tx, n.ty), which
     the layout sets. Same data, same picture: everything random is seeded.
     It settles out of sight: the map is shown at rest, and nothing is
     redrawn until the reader does something.
   • Drawing: arrows and shapes in SVG; labels as HTML on top (so that they
     can hold typeset math); a card for the node in hand.
   • Hover a node: what the adapter says lights up, and the card shows it
     (after a moment, so that a pointer passing over the map doesn't flash
     every node it crosses). Click it: it stays (the focus). Click empty
     space or press Esc to clear. A press that turns into a drag is no click:
     what was lit goes out at once. The card keeps clear of its node and of
     the pointer (see placeCard()); from a node onto its card, the node
     stays lit.
   • Drag nodes (a node the layout holds in place, n.fx, stays: dragging it
     pans); drag empty space to pan; scroll or pinch to zoom.
   • Search: as you type, matching nodes (every word) stay lit; Enter steps
     through them.
   • List view: the same information as text (the page's own HTML, a
     .cm-list with a .cm-list-item[data-id] per node): for screen readers,
     keyboards, and anyone who'd rather read than look. Full screen: the
     button, or Esc to leave.
   • Keyboard: the map is one Tab stop; the arrow keys move through the nodes
     in the order given (Home/End: first/last), each lighting as it's reached;
     Enter or Space focuses one.
   • page.html#id opens the map focused on that node; #cm-item-id opens the
     List view at it. A node asked for by name (these, a link in the list, a
     chip on the card) that visible() hides is shown first (reveal).
   • What's shown changes (refilter): nodes coming into view start beside
     those they're connected to; the map makes room, out of sight, then
     glides there, the view with it, as it does to a new layout.
   • Optional: arrows implied by longer paths left out (hideImplied: drawn,
     dashed, only while one end is hovered or in focus and the other lit); a
     second selection to compare with the focus (compare: shift-click); a
     whole connected piece dragged at once (dragPieces: shift-drag); labels
     shown only when the adapter says (showLabel).

   SPEC (everything but nodes is optional; defaults in brackets)
     nodes          [{ id, … }] in reading order (the keyboard's order). The
                    viewer adds to each: deps and users (nodes at the other
                    end of its incoming and outgoing arrows), r, w, x, y, vx,
                    vy, tx, ty, fx, fy, deg, hl (how it's marked: lit, …),
                    g (its SVG group), el (its label), li (its list entry),
                    text (for search).
                    Give every node the same fields in the same order (null
                    where there's nothing): JavaScript engines then run the
                    simulation several times faster (with a thousand nodes of
                    mixed shapes, a warm-up took 6 s instead of 1).
     edges          [{ source, target, … }] by id; duplicates and unknown ids
                    are dropped. Other fields are kept (for edge(), spring(), …).
     list           the List view's element [none]
     store          prefix of the names the reader's choices are kept under
                    in localStorage ["graph-view-"]
     layouts        { key: layout, … }; the first is the default
     layout         the default layout's key, if not the first
     radius(n)      a node's size [8]
     node(n)        { cls, d, aria, html }: classes for its group and shape,
                    the shape's SVG path (around 0,0), its accessible name,
                    and its label's HTML
     edge(e)        { cls, arrow }: classes for its line, and arrow: false to
                    draw it without an arrowhead [an arrowhead]
     passive(n)     whether n is only a waypoint: drawn, and part of the
                    simulation, but not chosen by a click, the keyboard or
                    search (hovering it still lights and shows the card)
                    [no node is]
     labelText(n)   its label as text, to estimate its width before it's drawn
     visible(n)     whether it is shown [always]
     lit(state)     the Set of nodes to light, or null; state is { hover,
                    focus, compare, matches, view } [hover or focus and its
                    neighbours; the matches]
     card(n, el, view)   fills the card (an empty <aside>)
     searchText(n)  what search looks in [its label]
     legend(el, view), controls(view) → [elements for the toolbar],
     setup(view)    (before nodes are drawn: e.g. extra layers and labels),
     onDraw(view, sizes)   (after every frame), listItem(li, n, view),
     reveal(n)      (n was asked for by name, or focused, but visible() hides
                    it: make sure it's shown),
     labelElements()      other HTML labels to typeset with MathJax
     underlay       class of an SVG layer to add under the arrows
     ariaLabel, searchLabel   text for screen readers
     hideImplied, compare, dragPieces   [false]
     showLabel(n, view)   whether n's label may be drawn [CSS decides];
                    labels not drawn, and those off screen, aren't repositioned
     declutter      labels never overlap: they're drawn in order of
                    labelPriority(n, lit) [lit first], each only if there's
                    room; zooming in makes room [false]
     labelMinScale  labels are never drawn smaller than this, zoomed out [0]
     minScale       nor shapes and arrowheads [0]
     coalesce       zooming and panning redraw at most once a frame [false]
     searchDelay    search once typing pauses this many ms [0: at every key]
     dragHeat       how much dragging a node stirs the rest of the map, from
                    0 (only what it bumps into moves) to 1 (as much as a new layout)
                    [0.3]. A layout may set its own; the page's data-drag-heat
                    on the root element wins over both.
     settleTime     seconds the map takes to come to rest once a dragged
                    node is let go [3]; then everything glides to a stop,
                    rather than freezing. (Whatever else stirs it, a new
                    layout or a change in what's shown, settles at the same
                    pace, but out of sight.) Likewise a layout's own, and
                    data-settle-time on the root.
     onHighlight(view, lit)   after the lit nodes are marked (e.g. extra classes)

   A layout: { name, place(view), pullX, pullY, spring(e), charge,
   chargeRange, linkDistance, labelGap, force(view, alpha), warm }. place() puts
   every node somewhere (x, y; vx = vy = 0) and sets its home (tx, ty);
   pullX and pullY are how hard nodes are drawn home (a node's own pullX or
   pullY wins); spring(e) → { k, vertical } is how strong an arrow is
   (vertical: it only pulls its ends to similar heights); charge (repulsion,
   negative), chargeRange (repulsion only between nodes closer than this),
   linkDistance (an arrow's rest length) and labelGap (how far apart labels
   at similar heights are pushed) have defaults; force() adds forces of its
   own, after the others, to vx and vy; warm is how many steps it cools
   for, out of sight, before the rest of the way [300]; alphaMin is how calm
   it must be to stop [0.001; a layout that starts almost settled can stop
   sooner]; dragHeat and settleTime as in SPEC. cache: true keeps where the
   layout came to rest, so that coming back to it costs nothing (only for a
   layout that depends on nothing but which nodes are shown).

   The view passed to the adapter's functions has: root, stage, canvas,
   layer (the SVG group that pans and zooms), underlay, labelLayer, card,
   t (the transform: map → screen is x·k + x0), nodes, edges, byId,
   active() and activeEdges() (those shown), layoutKey(), focus(),
   setFocus(n, center), setCompare(n), pickCompare(on) (the next node
   chosen becomes the comparison; Esc cancels), draw(), fit(), refilter() (after
   visible() changes), reheat(), rand() (seeded), ancestors(n),
   descendants(n), piece(n), store, and the helpers svg() and tag().

   An adapter starts with GraphView.start(name, init) (see start(): the map
   is drawn as soon as its markup has been read, not after the whole page
   and its scripts). GraphView.timings(), in the browser's console, says
   where a slow start went.
*/
(function () {
  "use strict";

  // ---------- tuning (a layout may set its own charge, chargeRange, linkDistance, labelGap) ----------
  const CHARGE = -260;             // repulsion between nodes
  const CHARGE_RANGE = 400;        // ... only between nodes closer than this
  const LINK_DISTANCE = 70;
  const LABEL_GAP = 18;            // labels at about the same height are pushed this far apart
  const ALPHA_MIN = 0.001, ALPHA_DECAY = 1 - Math.pow(0.001, 1 / 600), VELOCITY_KEEP = 0.85;
  const ZOOM_MIN = 0.15, ZOOM_MAX = 6;   // zooming out stops here, or at the whole map if that's smaller
  const TEXT_ZOOM_MAX = 1.5;       // zoomed in past this, labels and shapes stop growing
  const FAR = 0.7;                 // zoomed out past this, only lit nodes have labels (CSS: .is-far)
  const WARM = 300;                // ticks a layout cools for, out of sight, before the rest of the way (see rest())
  const REST_MAX = 240;            // ... which is never more ticks than this
  const NEAR_MARGIN = 0.25;        // neighbour lists reach this much further than the layout's chargeRange (see neighbours())
  // A change in what's shown: the map makes room (or closes up) out of sight,
  // this many ticks from this heat (enough to make room, little enough that
  // the rest of the map keeps its shape), then glides there.
  const RESETTLE = 200, RESETTLE_HEAT = 0.1;
  // Defaults for dragHeat and settleTime (see SPEC). A map at rest is not at
  // the balance its forces have when hot (the pushes that keep shapes and
  // labels apart don't cool with the rest), so the hotter a drag, the more
  // the whole map swims toward that other balance and back: a loosely held
  // layout (a weak pull home) wants a low dragHeat.
  const DRAG_HEAT = 0.3, SETTLE_TIME = 3;
  const COAST_STOP = 0.05;         // once settled, the glide ends when nothing moves this many screen px a frame
  const HOVER_DELAY = 150, UNHOVER_DELAY = 100;   // ms the pointer rests on a node (or off one) before it lights (or goes out)
  const CARD_CLEAR = 24;           // the card keeps this many px clear of its node and of the pointer

  const SVGNS = "http://www.w3.org/2000/svg";
  const reduceMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  // ---------- helpers ----------
  function svg(name, attrs, parent) {
    const e = document.createElementNS(SVGNS, name);
    for (const k in attrs) e.setAttribute(k, attrs[k]);
    if (parent) parent.appendChild(e);
    return e;
  }
  function tag(name, cls, parent, text) {
    const e = document.createElement(name);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    if (parent) parent.appendChild(e);
    return e;
  }
  // The reader's choices, kept by the browser if it can.
  function storage(prefix) {
    return {
      get(k) { try { return localStorage.getItem(prefix + k); } catch (e) { return null; } },
      set(k, v) { try { localStorage.setItem(prefix + k, v); } catch (e) { /* not remembered */ } },
    };
  }
  // MathJax may still be loading when the map is drawn: run fn once it's ready.
  function withMathJax(fn, tries = 50) {
    const mj = window.MathJax;
    if (mj && mj.startup && mj.startup.promise && mj.typesetPromise) mj.startup.promise.then(() => fn(mj)).catch(() => {});
    else if (tries > 0) setTimeout(() => withMathJax(fn, tries - 1), 200);
  }
  // Timings, for whoever wonders where a slow start went: marks in the
  // browser's own performance timeline ("graph-view:create", …), and
  // GraphView.timings() in the console: ms since the page was asked for.
  const mark = name => { try { performance.mark("graph-view:" + name); } catch (e) { /* no timings */ } };
  function timings() {
    const out = {};
    try {
      const nav = performance.getEntriesByType("navigation")[0];
      if (nav) { out.html = Math.round(nav.responseEnd); out.DOMContentLoaded = Math.round(nav.domContentLoadedEventStart); out.load = Math.round(nav.loadEventStart); }
      for (const e of performance.getEntriesByType("mark"))
        if (e.name.startsWith("graph-view:")) out[e.name.slice(11)] = Math.round(e.startTime);
    } catch (e) { /* no timings */ }
    return out;
  }
  // An adapter hands its init to start(name, init); it runs when
  // start(name) is called, which the shortcode's HTML does right after the
  // map's own markup (a one-line script: GraphView.start("name")), so that the
  // map needn't wait for the rest of the page and its scripts; failing
  // that, once the page has been read.
  const inits = new Map();
  function start(name, init) {
    if (init) {
      inits.set(name, init);
      if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", () => start(name));
      else start(name);
      return;
    }
    const fn = inits.get(name);
    if (fn) { inits.delete(name); fn(); }
  }
  // Until a map is drawn, its place is kept and its list waits out of sight
  // (graph-view.css); without JavaScript, the list is the page. Should a
  // map never start, its list comes back once the page has loaded.
  const html = document.documentElement;
  html.classList.add("graph-view-js");
  window.addEventListener("load", () => setTimeout(() => html.classList.remove("graph-view-js"), 0));
  // The page's #fragment, decoded ("" if it can't be: a stray % in a link).
  function hashId() { try { return decodeURIComponent(location.hash.slice(1)); } catch (e) { return ""; } }
  // shapes, centred at 0,0
  const circle = r => `M${r},0A${r},${r} 0 1,1 ${-r},0A${r},${r} 0 1,1 ${r},0Z`;
  function star(R, r) {
    let d = "";
    for (let i = 0; i < 10; i++) {
      const a = Math.PI * i / 5 - Math.PI / 2, q = i % 2 ? r : R;
      d += (i ? "L" : "M") + (q * Math.cos(a)).toFixed(2) + "," + (q * Math.sin(a)).toFixed(2);
    }
    return d + "Z";
  }
  const ICON = {
    enter: '<svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true"><path d="M1 6V1h5M10 1h5v5M15 10v5h-5M6 15H1v-5"/></svg>',
    leave: '<svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true"><path d="M6 1v5H1M15 6h-5V1M10 15v-5h5M1 10h5v5"/></svg>',
  };

  // Each map's arrowheads are its own (an arrow uses a marker by id, and a
  // second map using the first's would scale with the first's zoom and vanish
  // when the first is hidden): cm-arrow and cm-arrow-lit for the page's first
  // map, cm-arrow-2 and cm-arrow-2-lit for the second, and so on.
  let mapsMade = 0;
  function create(root, spec) {
    mark("create");
    const arrowId = "cm-arrow" + (++mapsMade > 1 ? "-" + mapsMade : "");
    let started = false;                          // (until the map is first shown, refilter() only refilters)
    // dragHeat, settleTime: the page's (data-drag-heat, data-settle-time), else the layout's, else the adapter's
    const number = (v, ok) => (v != null && v !== "" && Number.isFinite(+v) && ok(+v) ? +v : null);
    const pageOpts = {
      dragHeat: number(root.dataset.dragHeat, v => v >= 0 && v <= 1),
      settleTime: number(root.dataset.settleTime, v => v > 0),
    };
    const DEFAULTS = { dragHeat: DRAG_HEAT, settleTime: SETTLE_TIME };
    const opt = key => [pageOpts[key], layout[key], spec[key]].find(v => typeof v === "number" && Number.isFinite(v)) ?? DEFAULTS[key];
    const list = x => (Array.isArray(x) ? x : []);
    const nodes = list(spec.nodes);
    const store = storage(spec.store || "graph-view-");
    const LAYOUTS = spec.layouts || { free: { name: "Free", place: null, pullX: 0, pullY: 0 } };
    const firstLayout = Object.keys(LAYOUTS)[0];
    let layoutKey = [store.get("layout"), spec.layout].find(k => k && LAYOUTS[k]) || firstLayout;
    let layout = LAYOUTS[layoutKey];
    const visible = spec.visible || (() => true);
    const listEl = spec.list || null;
    const byId = new Map(nodes.map(n => [n.id, n]));
    const seen = new Set();
    const edges = list(spec.edges).filter(e => {
      const key = e.source + " " + e.target;
      if (!byId.has(e.source) || !byId.has(e.target) || seen.has(key)) return false;
      seen.add(key); return true;
    }).map(e => Object.assign({}, e, { source: byId.get(e.source), target: byId.get(e.target), lit: null }));
    const passive = spec.passive || (() => false);

    // ---------- model ----------
    let seed = 7;
    const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
    for (const n of nodes) { n.deps = []; n.users = []; }
    for (const e of edges) { e.target.deps.push(e.source); e.source.users.push(e.target); }
    for (const n of nodes) {
      n.r = spec.radius ? spec.radius(n) : 8;
      n.fx = n.fy = null;
      n.w = n.r + 5 + 6.8 * (spec.labelText ? spec.labelText(n) : String(n.label || n.id)).length;   // measured once drawn
      n.hl = -1;                                    // how it's marked (lit, focus, …), as last drawn
    }
    const ancestors = n => {
      const seen = new Set(), stack = [n];
      while (stack.length) for (const d of stack.pop().deps) if (!seen.has(d)) { seen.add(d); stack.push(d); }
      return seen;
    };
    const descendants = n => {
      const seen = new Set(), stack = [n];
      while (stack.length) for (const u of stack.pop().users) if (!seen.has(u)) { seen.add(u); stack.push(u); }
      return seen;
    };
    const piece = n => {                          // n's connected piece, arrows either way
      const seen = new Set([n]), stack = [n];
      while (stack.length) for (const m of (x => [...x.deps, ...x.users])(stack.pop())) if (!seen.has(m)) { seen.add(m); stack.push(m); }
      return seen;
    };

    // A layout's arrows: how strong each is, and whether it only pulls up/down.
    function useLayout() {
      for (const e of edges) {
        const s = layout.spring ? layout.spring(e) : null;
        e.k = s ? s.k : 1; e.vertical = !!(s && s.vertical);
      }
    }
    // Where every node starts (the layout's place()), from the same "random" start every time.
    function place() {
      seed = 7;
      useLayout();
      if (layout.place) layout.place(view);
      else for (const n of nodes) { n.x = (rand() - 0.5) * 400; n.y = (rand() - 0.5) * 400; n.tx = n.ty = 0; n.vx = n.vy = 0; }
    }

    // Which nodes and arrows are shown: visible() says which nodes; an arrow
    // is shown when both its ends are, and (hideImplied) no path through
    // other shown nodes already implies it.
    let active = nodes.slice();
    let activeEdges = edges.slice();
    let shownNodes = new Set(nodes), drawnEdges = new Set(edges);
    let implied = [];                               // arrows left out, drawn for now (dashed): see highlight()
    let keyed = active.filter(n => !passive(n));    // the keyboard's order: active, not passive
    const rested = new Map();                       // layout.cache: where such a layout came to rest ([x, y] for each shown node)
    function applyFilter() {
      rested.clear();
      active = nodes.filter(visible);
      const on = new Set(active);
      if (spec.hideImplied) {
        const memo = new Map();
        const above = n => {                         // shown ancestors, through shown nodes
          if (memo.has(n)) return memo.get(n);
          const s = new Set(); memo.set(n, s);
          for (const d of n.deps) if (on.has(d)) { s.add(d); for (const x of above(d)) s.add(x); }
          return s;
        };
        activeEdges = edges.filter(e => on.has(e.source) && on.has(e.target) &&
          !e.target.deps.some(d => d !== e.source && on.has(d) && above(d).has(e.source)));
      } else {
        activeEdges = edges.filter(e => on.has(e.source) && on.has(e.target));
      }
      for (const n of nodes) n.deg = 0;
      for (const e of activeEdges) { e.source.deg++; e.target.deg++; }
      const drawn = drawnEdges = new Set(activeEdges);
      shownNodes = on;
      for (const n of nodes) n.g.style.display = n.el.style.display = on.has(n) ? "" : "none";
      for (const e of edges) e.line.style.display = drawn.has(e) ? "" : "none";
      for (const e of implied) e.line.classList.remove("is-implied");
      implied = [];                                 // highlight() draws them again if they're still wanted
      keyed = active.filter(n => !passive(n));
      if (!on.has(tabStop)) setTabStop(keyed[0]);
    }

    // ---------- the simulation (in the manner of d3-force) ----------
    // alpha: how hot the simulation is (forces scale with it); target: what
    // it heads for (a drag's heat while dragging, else 0); dragging: a node
    // is in hand (so it runs even at no heat); cool: the cooling in
    // progress, { from, at } (alpha and time when it began)
    const sim = { alpha: 1, target: 0, dragging: false, cool: null, frame: null };
    // Which pairs of nodes can be close enough to push each other (within
    // the layout's chargeRange): found by trying every pair, then kept for
    // as long as nothing has moved far ("neighbour lists"). On a big map
    // with a short range, a step is then several times faster, and what it
    // computes is exactly the same, in the same order. near.start[i] to
    // near.start[i + 1]: where, in near.list, the nodes after active[i]
    // that were within range + margin of it are (by their place in active);
    // near.x, near.y: where every node was then.
    const near = { of: null, range: 0, margin: 0, start: null, list: [], x: null, y: null };
    function neighbours(range) {
      const N = active.length;
      if (near.of === active && near.range === range) {
        // still good while nobody has moved more than half the margin: two
        // nodes within range of each other now were within range + margin then
        const far = near.margin * near.margin / 4;
        let ok = true;
        for (let i = 0; i < N; i++) {
          const n = active[i], dx = n.x - near.x[i], dy = n.y - near.y[i];
          if (!(dx * dx + dy * dy <= far)) { ok = false; break; }
        }
        if (ok) return near;
      }
      if (near.of !== active) { near.x = new Float64Array(N); near.y = new Float64Array(N); near.start = new Int32Array(N + 1); }
      near.of = active; near.range = range; near.margin = range * NEAR_MARGIN;
      const reach = range + near.margin, reach2 = reach * reach, list = near.list;
      list.length = 0;
      for (let i = 0; i < N; i++) {
        const p = active[i], px = p.x, py = p.y;
        near.x[i] = px; near.y[i] = py; near.start[i] = list.length;
        for (let j = i + 1; j < N; j++) {
          const q = active[j], dx = q.x - px, dy = q.y - py;
          if (dx * dx + dy * dy <= reach2) list.push(j);
        }
      }
      near.start[N] = list.length;
      return near;
    }
    function tick() {
      const a = sim.alpha, N = active.length;
      const charge = layout.charge != null ? layout.charge : CHARGE;
      const range = layout.chargeRange != null ? layout.chargeRange : CHARGE_RANGE;
      const range2 = range * range;
      // (repulsion at any distance, as in a Free layout: every pair, no lists)
      const nb = Number.isFinite(range) ? neighbours(range) : null;
      const list = nb ? nb.list : null, start = nb ? nb.start : null;
      const rest = layout.linkDistance != null ? layout.linkDistance : LINK_DISTANCE;
      const labelGap = layout.labelGap != null ? layout.labelGap : LABEL_GAP;
      // (p's own numbers are kept in local variables through the inner loop,
      // which is where the time goes: the sums come out the same, sooner)
      for (let i = 0; i < N; i++) {
        const p = active[i], px = p.x, py = p.y, pr = p.r, pw = p.w;
        let pvx = p.vx, pvy = p.vy;
        for (let c = list ? start[i] : i + 1, to = list ? start[i + 1] : N; c < to; c++) {
          const q = active[list ? list[c] : c];
          let dx = q.x - px, dy = q.y - py, d2 = dx * dx + dy * dy;
          if (d2 > range2) continue;
          if (d2 < 1e-6) { dx = (rand() - 0.5) * 1e-2; dy = (rand() - 0.5) * 1e-2; d2 = dx * dx + dy * dy; }
          const f = charge * a / d2;                     // repulsion
          pvx += dx * f; pvy += dy * f; q.vx -= dx * f; q.vy -= dy * f;
          const d = Math.sqrt(d2), min = pr + q.r + 10;   // no overlapping shapes
          if (d < min) {
            const k = (min - d) / d * 0.35;
            pvx -= dx * k; pvy -= dy * k; q.vx += dx * k; q.vy += dy * k;
          }
          // no overlapping labels: a label runs to the right of its node, so
          // two nodes at about the same height whose labels would overlap are
          // pushed apart vertically
          const gap = labelGap - Math.abs(dy);
          if (gap > 0 && q.x - q.r < px + pw && px - pr < q.x + q.w) {
            const k = gap * 0.12 * (dy >= 0 ? 1 : -1);
            pvy -= k; q.vy += k;
          }
        }
        p.vx = pvx; p.vy = pvy;
      }
      // springs along arrows; a "vertical" arrow only pulls its ends to
      // similar heights
      for (const e of activeEdges) {
        const s = e.source, t = e.target;
        const cross = e.vertical;
        const dx = t.x + t.vx - s.x - s.vx, dy = t.y + t.vy - s.y - s.vy;
        const l = cross ? Math.abs(dy) || 1e-6 : Math.sqrt(dx * dx + dy * dy) || 1e-6;
        const strength = e.k;
        const k = (cross ? strength * Math.max(0, l - rest / 2) : strength * (l - rest)) / l
                  * a / Math.min(s.deg, t.deg), bias = s.deg / (s.deg + t.deg);
        if (!cross) { t.vx -= dx * k * bias; s.vx += dx * k * (1 - bias); }
        t.vy -= dy * k * bias; s.vy += dy * k * (1 - bias);
      }
      if (layout.force) layout.force(view, a);
      for (const n of active) {
        n.vx += (n.tx - n.x) * (n.pullX != null ? n.pullX : layout.pullX) * a;   // toward home
        n.vy += (n.ty - n.y) * (n.pullY != null ? n.pullY : layout.pullY) * a;
        if (n.fx != null) { n.x = n.fx; n.y = n.fy; n.vx = n.vy = 0; continue; }
        n.x += (n.vx *= VELOCITY_KEEP);
        n.y += (n.vy *= VELOCITY_KEEP);
      }
    }
    // A layout comes to rest out of sight: steps ticks from this heat,
    // cooling as it goes, then the rest of the way.
    function settle(steps, heat) {
      sim.alpha = heat; sim.target = 0; sim.cool = null;
      for (let i = 0; i < steps; i++) { tick(); sim.alpha -= sim.alpha * ALPHA_DECAY; }
      rest();
    }
    // How fast the map cools once nothing stirs it, per second: at the pace
    // that takes a drag's heat down to end (the layout's alphaMin) in
    // settleTime seconds.
    const calm = () => (layout.alphaMin != null ? layout.alphaMin : ALPHA_MIN);
    function coolRate(end) {
      const heat = opt("dragHeat");
      return Math.log((heat > end ? heat : Math.max(DRAG_HEAT, 2 * end)) / end) / opt("settleTime");
    }
    // The rest of the way, out of sight: what run() does in sight (at 60
    // frames a second), until everything is still. The map is then shown at
    // rest: nothing is redrawn until the reader does something. (Watching it
    // settle meant redrawing all of it for a couple of seconds, for a few
    // pixels' movement.)
    function rest() {
      const end = calm(), from = sim.alpha;
      if (from > end) {
        const steps = Math.min(REST_MAX, Math.ceil(Math.log(from / end) / coolRate(end) * 60));
        for (let i = 0; i < steps; i++) { sim.alpha = from * Math.pow(end / from, i / steps); tick(); }
      }
      for (let i = 0; i < 120 && coast(); i++);
      for (const n of active) n.vx = n.vy = 0;
      sim.alpha = 0; sim.target = 0; sim.cool = null;
    }
    // Forces off: everything glides on, slowing down; false once it's still.
    function coast() {
      let v = 0;
      for (const n of active) {
        if (n.fx != null) continue;
        n.x += (n.vx *= VELOCITY_KEEP); n.y += (n.vy *= VELOCITY_KEEP);
        v = Math.max(v, Math.abs(n.vx), Math.abs(n.vy));
      }
      return v * t.k > COAST_STOP;
    }
    // In sight: while a node is dragged, the simulation keeps the drag's heat;
    // otherwise it cools, by the clock (whatever the frame rate; see
    // coolRate()); then everything glides to a stop.
    function run() {
      if (sim.frame) return;
      let coasting = 0;
      const step = now => {
        sim.frame = null;
        if (sim.dragging || sim.target > 0) {
          sim.cool = null; coasting = 0;
          tick(); sim.alpha += (sim.target - sim.alpha) * ALPHA_DECAY;
        } else {
          if (!sim.cool) sim.cool = { from: sim.alpha, at: now };
          const end = calm();
          const a = sim.cool.from * Math.exp(-coolRate(end) * (now - sim.cool.at) / 1000);
          if (a > end) { sim.alpha = a; tick(); }
          else if (!coast() || ++coasting > 120) {
            for (const n of active) n.vx = n.vy = 0;
            sim.alpha = 0; sim.cool = null;
            draw();
            return;                                 // at rest, until something stirs it
          }
        }
        draw();
        sim.frame = requestAnimationFrame(step);
      };
      sim.frame = requestAnimationFrame(step);
    }
    // Stir the map: it heads for target (0: it cools at once), starting at least this hot.
    function reheat(target, heat = 0.3) { sim.target = target; sim.cool = null; if (sim.alpha < heat) sim.alpha = heat; run(); }

    // ---------- gliding ----------
    // After the map settles out of sight (a new layout, a change in what's
    // shown), the nodes glide from where they were (from: [x, y] for each
    // shown node, in order) to where it came to rest, and the view to show
    // the whole map, in the same frames; and there it stays (unless a node
    // is in hand by then: the simulation carries on).
    const GLIDE = 700;                              // ms
    let glide = null;                               // the glide under way: { nodes, from, to, at, t0, t1, start, view }
    function glideFrom(from) {
      const to = active.map(n => [n.x, n.y]);
      const t1 = fitTransform() || { ...t };
      if (reduceMotion) { t.k = t1.k; t.x = t1.x; t.y = t1.y; applyTransform(true); return; }
      glide = { nodes: active, from, to, at: new Map(active.map((n, i) => [n, to[i]])),
                t0: { ...t }, t1, start: performance.now(), view: true };
      active.forEach((n, i) => { n.x = from[i][0]; n.y = from[i][1]; });
      const step = now => {
        const g = glide, u = Math.min(1, Math.max(0, now - g.start) / GLIDE), e = u < 0.5 ? 2 * u * u : 1 - 2 * (1 - u) * (1 - u);
        g.nodes.forEach((n, i) => {
          if (n.fx != null) {                        // in hand, or held by the layout: let go, it stays there
            n.x = n.fx; n.y = n.fy; g.from[i] = g.to[i] = [n.x, n.y]; g.at.set(n, g.to[i]);
            return;
          }
          n.x = g.from[i][0] + (g.to[i][0] - g.from[i][0]) * e; n.y = g.from[i][1] + (g.to[i][1] - g.from[i][1]) * e;
        });
        // (unless the reader has taken the view in hand meanwhile)
        if (g.view) { t.x = g.t0.x + (g.t1.x - g.t0.x) * e; t.y = g.t0.y + (g.t1.y - g.t0.y) * e; t.k = g.t0.k * Math.pow(g.t1.k / g.t0.k, e); }
        applyTransform(true);                       // the nodes and the view, in the same frame
        if (u < 1) sim.frame = requestAnimationFrame(step); else { glide = null; sim.frame = null; if (sim.dragging || sim.alpha > 0) run(); }
      };
      sim.frame = requestAnimationFrame(step);
    }
    // Where n is headed (a glide under way), else where it is.
    const headed = n => (glide && glide.at.get(n)) || [n.x, n.y];
    // Everything stops where it is: a glide, or the simulation's frames.
    function stopMotion() {
      if (sim.frame) { cancelAnimationFrame(sim.frame); sim.frame = null; }
      glide = null;
    }
    // Nodes coming into view (fresh) start beside the shown nodes they're
    // connected to (else at their home), not where they were left when they
    // were last shown, or placed, which may be anywhere by now.
    function seat(fresh) {
      const isFresh = new Set(fresh), placed = new Set(active.filter(n => !isFresh.has(n)));
      let left = fresh;
      for (let pass = 0; pass < 3 && left.length; pass++) {      // a fresh node seated can seat others
        const next = [];
        for (const n of left) {
          let x = 0, y = 0, k = 0;
          for (const m of n.deps) if (placed.has(m)) { x += m.x; y += m.y; k++; }
          for (const m of n.users) if (placed.has(m)) { x += m.x; y += m.y; k++; }
          if (!k) { next.push(n); continue; }
          const a = 2 * Math.PI * rand(), d = n.r + 25 + 25 * rand();   // beside them, not on top
          n.x = x / k + d * Math.cos(a); n.y = y / k + d * Math.sin(a);
          placed.add(n);
        }
        left = next;
      }
      for (const n of left) { const a = 2 * Math.PI * rand(); n.x = n.tx + 30 * Math.cos(a); n.y = n.ty + 30 * Math.sin(a); }
      for (const n of fresh) { n.vx = n.vy = 0; if (n.fx != null) { n.x = n.fx; n.y = n.fy; } }
    }

    // ---------- DOM ----------
    root.textContent = "";
    const bar = tag("div", "cm-toolbar", root);
    const controls = tag("div", "cm-controls", bar);
    const views = tag("div", "cm-views", controls);
    views.setAttribute("role", "group"); views.setAttribute("aria-label", "View");
    const mapBtn = tag("button", "cm-button", views, "Map");
    const listBtn = tag("button", "cm-button", views, "List");
    if (!listEl) views.hidden = true;
    const searchBox = tag("input", "cm-search", controls);
    searchBox.type = "search"; searchBox.placeholder = "Search"; searchBox.name = "cm-search";
    searchBox.setAttribute("aria-label", spec.searchLabel || "Search");
    const countEl = tag("span", "cm-count", controls);
    countEl.setAttribute("aria-live", "polite");
    const legend = tag("div", "cm-legend", root);
    const buttons = tag("div", "cm-buttons", bar);
    const zoomOut = tag("button", "cm-button cm-map-only", buttons, "−"); zoomOut.setAttribute("aria-label", "Zoom out");
    const zoomIn = tag("button", "cm-button cm-map-only", buttons, "+"); zoomIn.setAttribute("aria-label", "Zoom in");
    const fitBtn = tag("button", "cm-button cm-map-only", buttons, "Fit");
    const fullBtn = tag("button", "cm-button cm-full", buttons);
    const layoutPick = tag("select", "cm-button cm-select cm-map-only", buttons);
    layoutPick.setAttribute("aria-label", "Layout"); layoutPick.name = "cm-layout";
    for (const key in LAYOUTS) {
      const o = tag("option", null, layoutPick, LAYOUTS[key].name); o.value = key;
      if (key === layoutKey) o.selected = true;
    }
    if (Object.keys(LAYOUTS).length < 2) layoutPick.hidden = true;

    // The stage holds three layers: the drawing (SVG: arrows and shapes), the
    // labels on top of it (HTML, so they can hold typeset math), and the card.
    const stage = tag("div", "cm-stage", root);
    const canvas = svg("svg", { class: "cm-svg", role: "group",
      "aria-label": (spec.ariaLabel || "A map of nodes and arrows.")
        + (listEl ? " The List view has the same information as text." : "") }, stage);
    const defs = svg("defs", {}, canvas);
    for (const [id, cls] of [[arrowId, "cm-arrowhead"], [arrowId + "-lit", "cm-arrowhead is-lit"]]) {
      const m = svg("marker", { id, viewBox: "0 -4 9 8", refX: 9, refY: 0, markerWidth: 7, markerHeight: 7,
                                 orient: "auto", markerUnits: "userSpaceOnUse" }, defs);
      svg("path", { d: "M0,-4L9,0L0,4Z", class: cls }, m);
    }
    const markers = [...defs.querySelectorAll("marker")];
    const layer = svg("g", { class: "cm-view" }, canvas);
    const underlay = spec.underlay ? svg("g", { class: spec.underlay }, layer) : null;
    const edgeLayer = svg("g", { class: "cm-edges" }, layer);
    const nodeLayer = svg("g", { class: "cm-nodes" }, layer);
    const labelLayer = tag("div", "cm-labels", stage);
    labelLayer.setAttribute("aria-hidden", "true");          // the nodes carry the names
    // ...and nothing in it takes the keyboard: MathJax makes each formula it
    // typesets a tab stop, and until the stops are taken off again (below) a
    // label's formula was one, inside a layer hidden from screen readers
    labelLayer.setAttribute("inert", "");
    const card = tag("aside", "cm-card", stage);
    card.hidden = true;
    card.setAttribute("aria-live", "polite");

    // ---------- view transform ----------
    // t maps the map's coordinates to the screen. Zooming in spreads things
    // out; past TEXT_ZOOM_MAX, shapes, labels and arrows stop growing (they
    // are drawn at a scale s < 1), so crowded spots open up.
    const t = { x: 0, y: 0, k: 1 };
    let zoomMin = ZOOM_MIN;
    const sizes = () => { const z = Math.max(Math.min(t.k, TEXT_ZOOM_MAX), spec.minScale || 0); return { z, s: z / t.k }; };

    // What the adapter's functions see.
    const view = {
      root, stage, canvas, layer, underlay, labelLayer, card, t, nodes, edges, byId, store,
      svg, tag, rand, ancestors, descendants, piece, sizes,
      active: () => active, activeEdges: () => activeEdges, layoutKey: () => layoutKey,
      focus: () => focus, compare: () => compare,
      setFocus: (n, center) => setFocus(n, center), setCompare: n => setCompare(n),
      pickCompare: on => { setPicking(on); highlight(); }, picking: () => picking,
      draw: () => draw(), fit: () => fit(), reheat: target => reheat(target || 0),
      refilter: () => refilter(), highlight: () => highlight(),
    };

    if (spec.legend) spec.legend(legend, view);
    const extra = spec.controls ? spec.controls(view) : [];
    buttons.prepend(layoutPick, ...extra);
    if (spec.setup) spec.setup(view);

    for (const e of edges) {
      const look = spec.edge ? spec.edge(e) || {} : {};
      e.arrow = look.arrow !== false;
      e.line = svg("line", { class: "cm-edge" + (look.cls ? " " + look.cls : "") }, edgeLayer);
      if (e.arrow) e.line.setAttribute("marker-end", `url(#${arrowId})`);
    }
    for (const n of nodes) {
      const look = spec.node ? spec.node(n) : {};
      const cls = look.cls ? " " + look.cls : "";
      n.g = svg("g", passive(n)
        ? { class: "cm-node cm-passive" + cls, role: "img", "aria-label": look.aria || String(n.label || n.id) }
        : { class: "cm-node" + cls, tabindex: -1, role: "button", "aria-label": look.aria || String(n.label || n.id) }, nodeLayer);
      n.g.dataset.id = n.id;
      svg("path", { d: look.d || circle(n.r), class: "cm-shape" + cls }, n.g);
      n.el = tag("div", "cm-label", labelLayer);
      n.el.innerHTML = look.html != null ? look.html : String(n.label || n.id);
      n.el.dataset.id = n.id;
    }
    if (listEl) {
      listEl.hidden = true;                         // (shown by setView(); meanwhile it isn't laid out with every measurement)
      root.appendChild(listEl);
      for (const li of listEl.querySelectorAll(".cm-list-item")) {
        const n = byId.get(li.dataset.id);
        if (!n) continue;
        n.li = li;
        const show = tag("button", "cm-list-show", li.querySelector(".cm-list-name"), "Show on the map");
        show.addEventListener("click", () => { setView("map"); reveal(n); setFocus(n, true); });
        if (spec.listItem) spec.listItem(li, n, view);
      }
    }
    const measure = ns => { for (const n of ns) if (n.el.offsetWidth) n.w = n.r + 5 + n.el.offsetWidth; };
    measure(nodes);
    // (again once the page's fonts are in: a label's width in the stand-in
    // font isn't its width)
    if (document.fonts && document.fonts.status !== "loaded" && document.fonts.ready)
      document.fonts.ready.then(() => { measure(nodes); draw(); }).catch(() => {});
    mark("built");
    const hasMath = el => el.querySelector(".math") !== null;
    const mathEls = [...(spec.labelElements ? spec.labelElements() : []), ...nodes.map(n => n.el)].filter(hasMath);
    if (mathEls.length) withMathJax(mj => mj.typesetPromise(mathEls).then(() => {
      // MathJax makes each formula a tab stop; the nodes already are
      for (const el of mathEls) for (const m of el.querySelectorAll("mjx-container")) m.setAttribute("tabindex", "-1");
      measure(nodes.filter(n => mathEls.includes(n.el)));
      draw();
      mark("math");
    }));

    function applyTransform(now) {                  // now: redraw at once, even with coalesce
      layer.setAttribute("transform", `translate(${t.x},${t.y}) scale(${t.k})`);
      stage.classList.toggle("is-far", t.k < FAR);
      if (now || !spec.coalesce) { applySizes(); draw(); }
      // coalesce: the rest once a frame (a new --cm-s restyles every arrow,
      // which is slow to do at every wheel event of a big map)
      else if (!drawSoon) { drawSoon = true; requestAnimationFrame(() => { drawSoon = false; applySizes(); draw(); }); }
    }
    function applySizes() {
      const { s } = sizes();
      canvas.style.setProperty("--cm-s", s);
      for (const m of markers) { m.setAttribute("markerWidth", 7 * s); m.setAttribute("markerHeight", 7 * s); }
    }
    let drawSoon = false;               // coalesce: one redraw a frame, however many zoom or pan events
    const toWorld = (cx, cy) => {
      const b = canvas.getBoundingClientRect();
      return { x: (cx - b.left - t.x) / t.k, y: (cy - b.top - t.y) / t.k };
    };
    function zoomAt(factor, cx, cy) {
      const b = canvas.getBoundingClientRect();
      const px = cx - b.left, py = cy - b.top;
      const k = Math.max(zoomMin, Math.min(ZOOM_MAX, t.k * factor));
      t.x = px - (px - t.x) * k / t.k; t.y = py - (py - t.y) * k / t.k; t.k = k;
      if (glide) glide.view = false;                // the reader's hand on the view: a glide leaves it be
      applyTransform();
    }
    let needFit = true;                 // fit() ran while the map was hidden (no real size yet)
    function fitTransform(at = n => [n.x, n.y]) {   // the transform that shows the whole map (with the nodes at at(n))
      const shown = active.length ? active : nodes;
      if (!shown.length) return null;
      needFit = !canvas.clientWidth;
      let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
      for (const n of shown) {
        const [x, y] = at(n);
        x0 = Math.min(x0, x - 20); x1 = Math.max(x1, x + Math.min(n.w, 220));
        y0 = Math.min(y0, y - 50); y1 = Math.max(y1, y + 20);
      }
      const w = canvas.clientWidth || 800, h = canvas.clientHeight || 600;
      const k = 0.92 * Math.min(w / (x1 - x0), h / (y1 - y0));
      zoomMin = Math.min(ZOOM_MIN, k);              // a big map can always be seen whole
      const fk = Math.max(zoomMin, Math.min(1.6, k));
      return { k: fk, x: (w - (x0 + x1) * fk) / 2, y: (h - (y0 + y1) * fk) / 2 };
    }
    function fit() {
      const f = fitTransform(headed);               // (a glide under way: the whole map where it's headed)
      if (glide) glide.view = false;
      if (!f) return;
      t.k = f.k; t.x = f.x; t.y = f.y;
      applyTransform();
    }
    function centerOn(n) {
      const w = canvas.clientWidth || 800, h = canvas.clientHeight || 600;
      if (glide && glide.view) {                    // a glide under way: it ends with n in the middle
        const [x, y] = headed(n), k = glide.t1.k;
        glide.t1 = { k, x: w / 2 - x * k, y: h / 2 - y * k };
        return;
      }
      t.x = w / 2 - n.x * t.k; t.y = h / 2 - n.y * t.k;
      applyTransform();
    }
    function ensureVisible(n) {         // centre on n only if it's off screen (or nearly)
      const w = canvas.clientWidth, h = canvas.clientHeight;
      const sx = t.x + n.x * t.k, sy = t.y + n.y * t.k, m = 40;
      if (w && h && (sx < m || sy < m || sx > w - m || sy > h - m)) centerOn(n);
    }
    // Something asked for n by name: the adapter makes sure it's shown.
    function reveal(n) { if (spec.reveal) spec.reveal(n, view); }

    // ---------- drawing ----------
    const px = v => v.toFixed(1) + "px";
    function draw() {
      const sz = sizes(), { z, s } = sz;
      for (const e of implied.length ? activeEdges.concat(implied) : activeEdges) {
        const p = e.source, q = e.target;
        const dx = q.x - p.x, dy = q.y - p.y, l = Math.sqrt(dx * dx + dy * dy) || 1;
        const a = (p.r + 2) * s / l, b = (e.arrow ? q.r * 1.3 + 3 : q.r + 1) * s / l;
        e.line.setAttribute("x1", p.x + dx * a); e.line.setAttribute("y1", p.y + dy * a);
        e.line.setAttribute("x2", q.x - dx * b); e.line.setAttribute("y2", q.y - dy * b);
      }
      const zl = Math.max(z, spec.labelMinScale || 0);
      const shown = spec.showLabel || spec.declutter ? labelsShown(z, zl) : null;
      for (const n of active) {
        n.g.setAttribute("transform", `translate(${n.x.toFixed(1)},${n.y.toFixed(1)}) scale(${s.toFixed(3)})`);
        const sx = t.x + n.x * t.k + (n.r + 5) * z, sy = t.y + n.y * t.k;
        if (shown) {
          const on = shown.has(n);
          if (n.el.hidden === on) n.el.hidden = !on;
          if (!on) continue;
        }
        n.el.style.transform = `translate(${px(sx)},${px(sy)}) translateY(-50%) scale(${zl.toFixed(3)})`;
      }
      if (spec.onDraw) spec.onDraw(view, sz);
    }

    // Which labels are drawn (with showLabel or declutter): those the adapter
    // allows, on screen, and (declutter) with room, in order of priority.
    // Zoomed out past FAR, only lit nodes' labels (as the CSS has it).
    function labelsShown(z, zl) {
      const W = canvas.clientWidth, H = canvas.clientHeight, m = 40, far = t.k < FAR;
      const out = [];
      for (const n of active) {
        if (far && !(litNow && litNow.has(n))) continue;
        if (spec.showLabel && !spec.showLabel(n, view)) continue;
        const x0 = t.x + n.x * t.k + (n.r + 5) * z, y = t.y + n.y * t.k;
        const w = Math.max(0, n.w - n.r - 5) * zl, h = 15 * zl;
        if (x0 > W + m || x0 + w < -m || y < -m || y > H + m) continue;
        out.push({ n, x0, x1: x0 + w, y0: y - h / 2, y1: y + h / 2 });
      }
      if (!spec.declutter) return new Set(out.map(c => c.n));
      const prio = spec.labelPriority || ((n, lit) => (n === focus || n === hover || n === compare ? 3 : lit && lit.has(n) ? 2 : 1));
      for (const c of out) c.p = prio(c.n, litNow, view);
      out.sort((a, b) => b.p - a.p);
      const CELL = 64, grid = new Map(), keep = new Set();
      const cells = (c, fn) => {
        for (let i = Math.floor(c.x0 / CELL); i <= Math.floor(c.x1 / CELL); i++)
          for (let j = Math.floor(c.y0 / CELL); j <= Math.floor(c.y1 / CELL); j++) if (fn(i + "," + j)) return true;
        return false;
      };
      for (const c of out) {
        const hit = cells(c, k => (grid.get(k) || []).some(o => c.x0 < o.x1 + 4 && o.x0 < c.x1 + 4 && c.y0 < o.y1 && o.y0 < c.y1));
        if (hit) continue;
        keep.add(c.n);
        cells(c, k => { (grid.get(k) || grid.set(k, []).get(k)).push(c); return false; });
      }
      return keep;
    }

    // ---------- highlighting and the card ----------
    let hover = null, focus = null, compare = null, picking = false, litNow = null;
    // Lit (unless the adapter says otherwise): on hover or focus, the node
    // and its direct neighbours; otherwise the search's matches. An arrow is
    // lit when both its ends are.
    function defaultLit({ hover, focus, matches }) {
      const n = focus || hover;
      if (n) return new Set([n, ...n.deps, ...n.users]);
      return matches;
    }
    // Only what changes is touched: on a big map, restyling every node and
    // arrow at each hover is slow.
    function highlight() {
      const lit = (spec.lit || defaultLit)({ hover, focus, compare, picking, matches, view }) || null;
      litNow = lit;
      stage.classList.toggle("has-highlight", !!lit);
      for (const n of nodes) {
        const hl = (lit && lit.has(n) ? 1 : 0) | (n === focus ? 2 : 0) | (n === hover || n === current ? 4 : 0)
                 | (spec.compare && n === compare ? 8 : 0);
        if (hl === n.hl) continue;
        n.hl = hl;
        for (const el of [n.g, n.el]) {
          el.classList.toggle("is-lit", !!(hl & 1));
          el.classList.toggle("is-focus", !!(hl & 2));
          el.classList.toggle("is-hover", !!(hl & 4));
          if (spec.compare) el.classList.toggle("is-compare", !!(hl & 8));
        }
      }
      // An arrow left out as implied (hideImplied) is drawn, dashed, while one
      // of its ends is hovered or in focus and the other is lit. Every lit
      // item is then joined to that one by what it cites or is cited by
      // directly: the longer path that stood in for the arrow may run through
      // items that aren't lit.
      const center = lit && spec.hideImplied ? focus || hover : null;
      const want = !center ? [] : edges.filter(e => (e.source === center || e.target === center) &&
        !drawnEdges.has(e) && shownNodes.has(e.source) && shownNodes.has(e.target) && lit.has(e.source) && lit.has(e.target));
      if (want.length || implied.length) {
        const keep = new Set(want);
        for (const e of implied) if (!keep.has(e)) { e.line.style.display = "none"; e.line.classList.remove("is-implied"); }
        for (const e of want) { e.line.style.display = ""; e.line.classList.add("is-implied"); }
        implied = want;
      }
      for (const e of edges) {
        const on = !!lit && lit.has(e.source) && lit.has(e.target);
        if (on === e.lit) continue;
        e.lit = on;
        e.line.classList.toggle("is-lit", on);
        if (e.arrow) e.line.setAttribute("marker-end", `url(#${arrowId}${on ? "-lit" : ""})`);
      }
      if (spec.onHighlight) spec.onHighlight(view, lit);
      showCard(hover || focus || current);
      if (spec.showLabel || spec.declutter || implied.length) draw();   // which labels show depends on what's lit; implied arrows need placing
    }
    let shownInCard = null, cardFor = null;
    function showCard(n) {
      const key = n && spec.compare ? [n.id, focus && focus.id, compare && compare.id, picking].join(" ") : n;
      if (key === cardFor) return;
      cardFor = key; shownInCard = n;
      if (!n) { card.hidden = true; cardSpot = 0; return; }
      card.hidden = false;
      card.textContent = "";
      if (spec.card) spec.card(n, card, view);
      else tag("p", null, card, String(n.label || n.id));
      placeCard(n);
      withMathJax(mj => {
        if (shownInCard !== n) return;
        if (mj.typesetClear) mj.typesetClear([card]);
        return mj.typesetPromise([card]).then(() => { if (shownInCard === n) placeCard(n); });   // (typeset, it may be taller)
      });
    }
    // Where the card goes: clear of the node it's about and of the pointer,
    // so that it never covers what the reader is pointing at (a card that
    // came up under the pointer took the pointer off its node, which hid the
    // card, which put the pointer back on the node, …). It stays where it is
    // if it can; else the other side; else, shorter, along the bottom or the
    // top (graph-view.css). Under the reader's hand, it doesn't move.
    const CARD_SPOTS = [[], ["is-left"], ["is-low"], ["is-low", "is-left"], ["is-high"], ["is-high", "is-left"]];
    let cardSpot = 0, pointerAt = null;
    function placeCard(n) {
      if (card.matches(":hover")) return;
      const b = canvas.getBoundingClientRect();
      if (!b.width) return;                         // hidden (the List view)
      const keep = [[b.left + t.x + n.x * t.k, b.top + t.y + n.y * t.k, n.r * sizes().z + CARD_CLEAR]];   // x, y, room around
      if (pointerAt) keep.push([pointerAt.x, pointerAt.y, CARD_CLEAR]);
      const put = i => { for (const cls of ["is-left", "is-low", "is-high"]) card.classList.toggle(cls, CARD_SPOTS[i].includes(cls)); };
      const clear = room => {
        const c = card.getBoundingClientRect();
        return keep.every(([x, y, r]) => x < c.left - r * room || x > c.right + r * room || y < c.top - r * room || y > c.bottom + r * room);
      };
      // (with room to spare; on a small stage, at least not on top of them)
      for (const room of [1, 0])
        for (const i of [cardSpot, ...CARD_SPOTS.keys()]) { put(i); if (clear(room)) { cardSpot = i; return; } }
      put(cardSpot = 0);
    }

    // ---------- search ----------
    // (what search looks in is put together at the first search: it can be a
    // lot of text)
    for (const n of nodes) n.text = "";
    let matches = null, current = null, texts = false;
    function search() {
      const words = searchBox.value.toLowerCase().split(/\s+/).filter(Boolean);
      if (words.length && !texts) {
        texts = true;
        for (const n of nodes) n.text = (spec.searchText ? spec.searchText(n) : String(n.label || n.id)).toLowerCase();
      }
      matches = words.length ? new Set(keyed.filter(n => words.every(w => n.text.includes(w)))) : null;
      current = null;
      for (const n of nodes) if (n.li) n.li.classList.remove("is-current");
      showCount(); highlight(); filterList();
    }
    // In the List view, only the matches it lists (a list may leave some nodes out)
    const stepped = () => keyed.filter(n => matches.has(n) && (viewMode !== "list" || n.li));
    function showCount() {
      const k = !matches ? null : viewMode === "list" ? stepped().length : matches.size;
      countEl.textContent = k == null ? "" : k === 1 ? "1 match" : (k || "No") + " matches";
    }
    function clearSearch() { searchBox.value = ""; search(); }
    function stepMatch(back) {                     // Enter / Shift+Enter: the next match, in the nodes' order
      const found = stepped();
      if (!found.length) return;
      const i = found.indexOf(current);
      current = found[(i + (back ? -1 : 1) + found.length) % found.length];
      if (viewMode === "list") {
        for (const n of nodes) if (n.li) n.li.classList.toggle("is-current", n === current);
        if (current.li) current.li.scrollIntoView({ block: "center" });
      } else { centerOn(current); highlight(); }
    }
    function filterList() {
      if (!listEl) return;
      for (const n of nodes) if (n.li) n.li.hidden = !visible(n) || (!!matches && !matches.has(n));
      for (const sec of listEl.querySelectorAll(".cm-list-chapter")) sec.hidden = !sec.querySelector(".cm-list-item:not([hidden])");
    }
    // visible() changed: drop a focus that's now hidden, and redo what depends
    // on it. Nodes coming into view start beside what they're connected to;
    // the map makes room for them (or closes up), out of sight, then glides
    // there, the view with it.
    function refilter() {
      if (focus && !visible(focus)) setFocus(null);
      if (compare && !visible(compare)) compare = null;
      const was = new Set(active);
      applyFilter(); search();
      if (!started) return;                         // the start lays out whatever's shown then
      stopMotion();
      seat(active.filter(n => !was.has(n)));
      const from = active.map(n => [n.x, n.y]);
      settle(RESETTLE, RESETTLE_HEAT);              // out of sight, from where it is
      glideFrom(from);
    }

    // ---------- views ----------
    let viewMode = "map";
    function setView(v, remember = true) {
      viewMode = listEl ? v : "map";
      root.classList.toggle("is-list", viewMode === "list");
      stage.hidden = viewMode === "list";
      if (listEl) listEl.hidden = viewMode !== "list";
      if (viewMode === "map" && needFit) { fit(); if (focus) centerOn(focus); }
      mapBtn.setAttribute("aria-pressed", viewMode === "map");
      listBtn.setAttribute("aria-pressed", viewMode === "list");
      if (remember) store.set("view", viewMode);
      showCount();
    }

    // ---------- full screen (or, where a browser can't, the whole window) ----------
    const isFull = () => document.fullscreenElement === root || root.classList.contains("is-expanded");
    function expand(on) {
      root.classList.toggle("is-expanded", on);
      document.documentElement.classList.toggle("cm-locked", on);
      fullChanged();
    }
    function setFull(on) {
      if (on && root.requestFullscreen) root.requestFullscreen().catch(() => expand(true));
      else if (on) expand(true);
      else if (document.fullscreenElement === root) document.exitFullscreen();
      else expand(false);
    }
    function fullChanged() {
      const on = isFull();
      root.classList.toggle("is-full", on);
      fullBtn.innerHTML = on ? ICON.leave : ICON.enter;
      fullBtn.setAttribute("aria-label", on ? "Leave full screen" : "Full screen");
      fullBtn.setAttribute("aria-pressed", on);
    }
    fullChanged();
    // When the drawing changes size (full screen, a window resize), keep what
    // was in the middle in the middle.
    let size = null;
    if (window.ResizeObserver) new ResizeObserver(() => {
      const w = canvas.clientWidth, h = canvas.clientHeight;
      if (!w || !h) return;                        // hidden: the List view
      if (size) { t.x += (w - size.w) / 2; t.y += (h - size.h) / 2; applyTransform(); }
      size = { w, h };
    }).observe(stage);

    function setFocus(n, center) {
      if (n && !visible(n)) reveal(n);              // (e.g. a chip on the card for an example, with examples hidden)
      focus = n;
      if (!n) { compare = null; if (picking) setPicking(false); }
      try { history.replaceState(null, "", n ? "#" + n.id : location.pathname + location.search); }
      catch (e) { /* a browser may refuse (Safari: after 100 changes in 30 s); the address just isn't updated */ }
      if (n) setTabStop(n);
      if (n && center) centerOn(n);
      highlight();
    }
    // The second selection, compared with the focus (spec.compare).
    function setCompare(n) {
      compare = n && n !== focus ? n : null;
      setPicking(false);
      highlight();
    }
    // "Compare with…": the next node chosen (click, tap, Enter) becomes the comparison.
    function setPicking(on) {
      picking = !!on && !!focus;
      stage.classList.toggle("is-picking", picking);
    }

    // ---------- keyboard ----------
    // The nodes share one Tab stop (a "roving" tabindex): Tab reaches the
    // current node; the arrow keys move through the others in order.
    let tabStop = null;
    function setTabStop(n) {
      if (!n || n === tabStop) return;
      if (tabStop) tabStop.g.setAttribute("tabindex", "-1");
      tabStop = n; n.g.setAttribute("tabindex", "0");
    }
    function moveTo(n) {
      if (!n) return;
      setTabStop(n); ensureVisible(n); n.g.focus();
    }

    // ---------- pointer and keyboard ----------
    // Shapes and labels both stand for their node.
    const nodeAt = el => {
      const h = el && el.closest ? el.closest(".cm-node, .cm-label") : null;
      return h ? byId.get(h.dataset.id) : null;
    };
    const inCard = el => !!(el && el.closest && el.closest(".cm-card"));
    const pointers = new Map();
    let gesture = null;   // { kind: "node" | "pan" | "pinch", … }
    stage.addEventListener("pointerdown", ev => {
      if (inCard(ev.target) || ev.button !== 0) return;
      if (pointers.size >= 2) return;                 // a third finger changes nothing
      stage.setPointerCapture(ev.pointerId);
      pointers.set(ev.pointerId, { x: ev.clientX, y: ev.clientY });
      if (pointers.size === 2) {
        if (gesture && gesture.kind === "node") {          // a second finger: the drag ends, the pinch begins
          if (gesture.group) for (const { m } of gesture.group) m.fx = m.fy = null;
          if (!gesture.held) gesture.node.fx = gesture.node.fy = null;
          sim.target = 0; sim.dragging = false; sim.cool = null;
        }
        const [p, q] = [...pointers.values()];
        gesture = { kind: "pinch", d: Math.hypot(p.x - q.x, p.y - q.y) };
        return;
      }
      const n = nodeAt(ev.target);
      gesture = { kind: n ? "node" : "pan", node: n, held: !!n && n.fx != null,
                  x: ev.clientX, y: ev.clientY, moved: false, shift: ev.shiftKey };
    });
    stage.addEventListener("pointermove", ev => {
      pointerAt = { x: ev.clientX, y: ev.clientY };
      if (pointers.has(ev.pointerId)) pointers.set(ev.pointerId, { x: ev.clientX, y: ev.clientY });
      if (!gesture) return;
      if (gesture.kind === "pinch" && pointers.size === 2) {
        const [p, q] = [...pointers.values()];
        const d = Math.hypot(p.x - q.x, p.y - q.y);
        zoomAt(d / gesture.d, (p.x + q.x) / 2, (p.y + q.y) / 2);
        gesture.d = d;
        return;
      }
      const dx = ev.clientX - gesture.x, dy = ev.clientY - gesture.y;
      if (!gesture.moved && Math.hypot(dx, dy) < 4) return;
      if (!gesture.moved && gesture.kind === "node" && !gesture.held && gesture.shift && spec.dragPieces) {
        // shift-drag: the node's whole connected piece moves with it, rigidly
        const start = toWorld(gesture.x, gesture.y);
        gesture.group = [...piece(gesture.node)].filter(m => m.fx == null)
          .map(m => ({ m, ox: m.x - start.x, oy: m.y - start.y }));
      }
      if (!gesture.moved) {
        // a press that moves is a drag, not a click: what the pointer lit
        // goes out at once (and, while dragging, without fading)
        stage.classList.add("is-dragging");
        if (hover || under || hoverTimer) hoverNow(null);
      }
      gesture.moved = true;
      if (gesture.kind === "node" && !gesture.held) {
        const w = toWorld(ev.clientX, ev.clientY);
        if (gesture.group) {
          for (const { m, ox, oy } of gesture.group) { m.fx = w.x + ox; m.fy = w.y + oy; m.x = m.fx; m.y = m.fy; }
          draw();
          if (!reduceMotion) { sim.dragging = true; reheat(opt("dragHeat"), opt("dragHeat")); }
          return;
        }
        gesture.node.fx = w.x; gesture.node.fy = w.y;
        if (reduceMotion) { gesture.node.x = w.x; gesture.node.y = w.y; draw(); }
        else { sim.dragging = true; reheat(opt("dragHeat"), opt("dragHeat")); }
      } else if (gesture.kind === "pan" || gesture.held) {
        t.x += dx; t.y += dy; gesture.x = ev.clientX; gesture.y = ev.clientY;
        if (glide) glide.view = false;              // the reader's hand on the view: a glide leaves it be
        applyTransform();
      }
    });
    function endGesture(ev) {
      if (!pointers.delete(ev.pointerId) || !gesture) return;
      stage.classList.remove("is-dragging");
      if (gesture.kind === "pinch") { gesture = null; return; }   // lifting either finger ends a pinch
      if (gesture.kind === "node") {
        if (!gesture.moved && !passive(gesture.node)) {
          if ((gesture.shift || picking) && spec.compare && focus) setCompare(gesture.node === compare ? null : gesture.node);
          else setFocus(gesture.node === focus ? null : gesture.node, false);
        }
        if (gesture.group) for (const { m } of gesture.group) m.fx = m.fy = null;
        if (!gesture.held) gesture.node.fx = gesture.node.fy = null;
        sim.target = 0; sim.dragging = false; sim.cool = null;   // it settles from here, in settleTime
      } else if (gesture.kind === "pan" && !gesture.moved) {
        setFocus(null);
      }
      gesture = null;
    }
    stage.addEventListener("pointerup", endGesture);
    stage.addEventListener("pointercancel", endGesture);
    stage.addEventListener("wheel", ev => {
      if (inCard(ev.target)) return;                         // the card scrolls
      ev.preventDefault();
      const unit = ev.deltaMode === 1 ? 25 : ev.deltaMode === 2 ? canvas.clientHeight || 600 : 1;   // lines (a mouse wheel in Firefox), pages, or pixels
      zoomAt(Math.exp(-ev.deltaY * unit * 0.0015), ev.clientX, ev.clientY);
    }, { passive: false });
    // Hover: the node under the pointer (under, or null) lights once the
    // pointer has rested there a moment; until then the last one stays lit.
    // While a button is down, the pointer belongs to the stage (pointer
    // capture), so the over and out that come with that mean nothing.
    let under = null, hoverTimer = 0;
    function hoverSoon(n) {
      under = n;
      clearTimeout(hoverTimer); hoverTimer = 0;
      if (n === hover) return;
      hoverTimer = setTimeout(() => { hoverTimer = 0; hover = under; highlight(); }, n ? HOVER_DELAY : UNHOVER_DELAY);
    }
    function hoverNow(n) { clearTimeout(hoverTimer); hoverTimer = 0; under = hover = n; highlight(); }
    stage.addEventListener("pointerover", ev => {
      pointerAt = { x: ev.clientX, y: ev.clientY };
      if (gesture) return;
      const n = nodeAt(ev.target);
      if (n && n !== under) hoverSoon(n);
    });
    // The card counts as the node it shows: from that node onto its card,
    // the node stays lit (and the card stays, to be read or clicked); it
    // goes out when the pointer leaves both.
    stage.addEventListener("pointerout", ev => {
      if (gesture) return;
      const to = ev.relatedTarget;
      if (inCard(ev.target)) {
        if (under && !inCard(to) && nodeAt(to) !== under) hoverSoon(null);
        return;
      }
      const n = nodeAt(ev.target);
      if (!n || n !== under || nodeAt(to) === n) return;       // e.g. shape → its label
      if (inCard(to) && shownInCard === n) return;
      hoverSoon(null);
    });
    stage.addEventListener("pointerleave", () => { pointerAt = null; });
    nodeLayer.addEventListener("keydown", ev => {
      const n = nodeAt(ev.target);
      if (!n) return;
      const i = keyed.indexOf(n), last = keyed.length - 1;
      const next = { ArrowDown: i + 1, ArrowRight: i + 1, ArrowUp: i - 1, ArrowLeft: i - 1, Home: 0, End: last }[ev.key];
      if (next !== undefined) { ev.preventDefault(); moveTo(keyed[Math.max(0, Math.min(last, next))]); }
      else if ((ev.key === "Enter" || ev.key === " ") && (ev.shiftKey || picking) && spec.compare && focus) { ev.preventDefault(); setCompare(n === compare ? null : n); }
      else if (ev.key === "Enter" || ev.key === " ") { ev.preventDefault(); setFocus(n === focus ? null : n, true); }
    });
    // A node reached with the keyboard lights at once. A click focuses it
    // too, but there the pointer decides (a press that becomes a drag
    // shouldn't light anything).
    const byKeyboard = el => { try { return el.matches(":focus-visible"); } catch (e) { return true; } };
    nodeLayer.addEventListener("focusin", ev => {
      const n = nodeAt(ev.target);
      if (!n) return;
      setTabStop(n);
      if (byKeyboard(ev.target)) hoverNow(n);
    });
    nodeLayer.addEventListener("focusout", ev => {
      const n = nodeAt(ev.target);
      if (n && hover === n && !n.g.matches(":hover") && !n.el.matches(":hover")) hoverNow(null);
    });
    // Esc: first the comparison, then the focus, then the search, then full
    // screen (a browser's own full screen ends on Esc by itself).
    document.addEventListener("keydown", ev => {
      if (ev.key !== "Escape") return;
      if (picking) { setPicking(false); highlight(); }
      else if (compare) setCompare(null);
      else if (focus) setFocus(null);
      else if (searchBox.value) clearSearch();
      else if (root.classList.contains("is-expanded")) setFull(false);
    });
    // searchDelay: search once typing pauses (Enter searches at once)
    let searchSoon = null;
    const searchNow = () => { if (searchSoon) { clearTimeout(searchSoon); searchSoon = null; search(); } };
    searchBox.addEventListener("input", spec.searchDelay
      ? () => { clearTimeout(searchSoon); searchSoon = setTimeout(() => { searchSoon = null; search(); }, spec.searchDelay); }
      : search);
    searchBox.addEventListener("keydown", ev => {
      if (ev.key === "Enter") searchNow();
      if (ev.key === "Enter" && matches && matches.size) { ev.preventDefault(); stepMatch(ev.shiftKey); }
      else if (ev.key === "Escape" && searchBox.value) { ev.preventDefault(); ev.stopPropagation(); clearSearch(); }
    });
    // Printing: the list, with every entry's details open (closed ones wouldn't print).
    let opened = [];
    window.addEventListener("beforeprint", () => {
      if (!listEl) return;
      opened = [...listEl.querySelectorAll("details:not([open])")];
      for (const d of opened) d.open = true;
    });
    window.addEventListener("afterprint", () => { for (const d of opened) d.open = false; opened = []; });
    mapBtn.addEventListener("click", () => setView("map"));
    listBtn.addEventListener("click", () => setView("list"));
    fullBtn.addEventListener("click", () => setFull(!isFull()));
    document.addEventListener("fullscreenchange", fullChanged);
    window.addEventListener("hashchange", () => {           // e.g. a link to #node-id on this page
      const h = hashId(), n = byId.get(h);
      if (n && n !== focus && !passive(n)) { setView("map"); reveal(n); setFocus(n, true); }
      // a link in the list to an entry that's hidden (an example, with
      // examples hidden; one the search leaves out): it's shown
      const m = listEl && h.startsWith("cm-item-") ? byId.get(h.slice(8)) : null;
      if (m && m.li && m.li.hidden) {
        if (!visible(m)) reveal(m);
        if (matches && !matches.has(m)) clearSearch();
        m.li.scrollIntoView({ block: "center" });
      }
    });
    const zoomCenter = f => { const b = canvas.getBoundingClientRect(); zoomAt(f, b.left + b.width / 2, b.top + b.height / 2); };
    zoomIn.addEventListener("click", () => zoomCenter(1.3));
    zoomOut.addEventListener("click", () => zoomCenter(1 / 1.3));
    fitBtn.addEventListener("click", fit);
    // A new layout settles out of sight, then everything glides there. Until
    // the glide starts, the page keeps showing the map as it was: nothing is
    // drawn where it's headed first.
    layoutPick.addEventListener("change", () => {
      layoutKey = layoutPick.value; layout = LAYOUTS[layoutKey];
      store.set("layout", layoutKey);
      stopMotion();
      const from = active.map(n => [n.x, n.y]);
      place();
      const kept = layout.cache ? rested.get(layoutKey) : null;
      if (kept && kept.length === active.length) {
        active.forEach((n, i) => { n.x = kept[i][0]; n.y = kept[i][1]; n.vx = n.vy = 0; });
        sim.alpha = 0; sim.target = 0; sim.cool = null;
      } else {
        settle(layout.warm != null ? layout.warm : WARM, 1);
        if (layout.cache) rested.set(layoutKey, active.map(n => [n.x, n.y]));
      }
      glideFrom(from);
    });

    // ---------- start ----------
    const hash = hashId();
    const fromHash = byId.has(hash) && !passive(byId.get(hash)) ? byId.get(hash) : null;
    const listed = listEl && hash.startsWith("cm-item-") ? byId.get(hash.slice(8)) : null;
    const listItem = listed && listed.li ? listed : null;
    for (const n of [fromHash, listItem]) if (n && !visible(n)) reveal(n);   // (e.g. examples shown, if it's one) before anything is laid out
    place();
    applyFilter(); filterList();
    settle(layout.warm != null ? layout.warm : WARM, 1);       // the map is shown at rest
    if (layout.cache) rested.set(layoutKey, active.map(n => [n.x, n.y]));
    mark("settled");
    setView(fromHash ? "map" : listItem ? "list" : store.get("view") || "map", false);   // (a link's view isn't the reader's choice)
    fit();
    started = true;
    if (fromHash) setFocus(fromHash, true); else highlight();
    if (listItem) {                            // after the browser's own jump to the anchor
      const show = () => setTimeout(() => listItem.li.scrollIntoView({ block: "center" }), 0);
      if (document.readyState === "complete") show(); else window.addEventListener("load", show, { once: true });
    }
    mark("shown");
    requestAnimationFrame(() => mark("painted"));
    return view;
  }

  window.GraphView = { create, start, timings, svg, tag, storage, withMathJax, shapes: { circle, star } };
})();
