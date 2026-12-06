// Usage: node t3-test.mjs <path-to-findPath.ts>
import { pathToFileURL } from "node:url";

const file = process.argv[2];
let findPath;
try {
  ({ findPath } = await import(pathToFileURL(file).href));
} catch (e) {
  console.log(`LOAD_FAIL ${e.message.split("\n")[0]}`);
  process.exit(1);
}

const results = [];
function check(name, fn) {
  try {
    const r = fn();
    results.push([name, r === true ? "PASS" : `FAIL (${r})`]);
  } catch (e) {
    results.push([name, `ERROR (${e.message.split("\n")[0]})`]);
  }
}
function valid(grid, path, s, g) {
  if (!Array.isArray(path)) return "not an array";
  if (path[0].x !== s.x || path[0].y !== s.y) return "does not start at start";
  const last = path[path.length - 1];
  if (last.x !== g.x || last.y !== g.y) return "does not end at goal";
  for (let i = 0; i < path.length; i++) {
    const c = path[i];
    if (grid[c.y]?.[c.x] !== 0) return `cell ${i} not walkable`;
    if (i > 0) {
      const p = path[i - 1];
      if (Math.abs(c.x - p.x) + Math.abs(c.y - p.y) !== 1) return `step ${i} not 4-adjacent`;
    }
  }
  return true;
}
function shortest(grid, s, g, expectedLen) {
  const p = findPath(grid, s, g);
  const v = valid(grid, p, s, g);
  if (v !== true) return v;
  return p.length === expectedLen ? true : `length ${p.length}, expected ${expectedLen}`;
}

const open3 = [[0,0,0],[0,0,0],[0,0,0]];
const maze = [
  [0,1,0,0,0],
  [0,1,0,1,0],
  [0,0,0,1,0],
  [1,1,1,1,0],
  [0,0,0,0,0],
];
const walled = [[0,1,0],[1,1,0],[0,0,0]];
const wide = [[0,0,0,0,0],[0,1,1,1,0]];

check("open 3x3 shortest", () => shortest(open3, {x:0,y:0}, {x:2,y:2}, 5));
check("maze shortest", () => shortest(maze, {x:0,y:0}, {x:0,y:4}, 17));
check("unreachable -> null", () => findPath(walled, {x:0,y:0}, {x:2,y:2}) === null || "not null");
check("start == goal -> [start]", () => { const p = findPath(open3, {x:1,y:1}, {x:1,y:1}); return (Array.isArray(p) && p.length === 1 && p[0].x === 1 && p[0].y === 1) || JSON.stringify(p); });
check("start on wall -> null", () => findPath(maze, {x:1,y:0}, {x:0,y:4}) === null || "not null");
check("goal out of bounds -> null", () => findPath(open3, {x:0,y:0}, {x:5,y:0}) === null || "not null");
check("non-square grid", () => shortest(wide, {x:0,y:1}, {x:4,y:1}, 7));
check("input not modified", () => { const g = JSON.parse(JSON.stringify(maze)); findPath(g, {x:0,y:0}, {x:0,y:4}); return JSON.stringify(g) === JSON.stringify(maze) || "grid changed"; });
check("200x200 under 1s", () => {
  const big = Array.from({ length: 200 }, () => Array(200).fill(0));
  const t = performance.now();
  const r = shortest(big, {x:0,y:0}, {x:199,y:199}, 399);
  const ms = performance.now() - t;
  if (r !== true) return r;
  return ms < 1000 || `${ms.toFixed(0)} ms`;
});

for (const [n, r] of results) console.log(`${r.startsWith("PASS") ? "PASS" : "FAIL"}  ${n}${r === "PASS" ? "" : "  -> " + r}`);
console.log(`SCORE ${results.filter(r => r[1] === "PASS").length}/${results.length}`);
