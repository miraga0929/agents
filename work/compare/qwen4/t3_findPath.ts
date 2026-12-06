export function findPath(
  grid: number[][],
  start: { x: number; y: number },
  goal: { x: number; y: number }
): { x: number; y: number }[] | null {
  if (!Array.isArray(grid) || grid.length === 0) return null;

  const height = grid.length;
  const width = grid[0] ? grid[0].length : 0;
  if (width === 0) return null;

  const inBounds = (x: number, y: number): boolean =>
    typeof x === "number" &&
    typeof y === "number" &&
    Number.isInteger(x) &&
    Number.isInteger(y) &&
    x >= 0 &&
    x < width &&
    y >= 0 &&
    y < height;

  if (!inBounds(start.x, start.y) || !inBounds(goal.x, goal.y)) return null;
  if (grid[start.y][start.x] !== 0 || grid[goal.y][goal.x] !== 0) return null;

  const startIdx = start.y * width + start.x;
  const goalIdx = goal.y * width + goal.x;

  if (startIdx === goalIdx) {
    return [{ x: start.x, y: start.y }];
  }

  const size = width * height;
  const cameFrom = new Int32Array(size).fill(-1);
  const visited = new Uint8Array(size);

  const queue = new Int32Array(size);
  let head = 0;
  let tail = 0;

  queue[tail++] = startIdx;
  visited[startIdx] = 1;
  cameFrom[startIdx] = -2; // start marker

  let found = false;

  while (head < tail && !found) {
    const current = queue[head++];
    const cx = current % width;
    const cy = (current - cx) / width;

    // up
    if (cy > 0) {
      const n = current - width;
      if (!visited[n] && grid[cy - 1][cx] === 0) {
        visited[n] = 1;
        cameFrom[n] = current;
        if (n === goalIdx) {
          found = true;
        } else {
          queue[tail++] = n;
        }
      }
    }
    // down
    if (cy < height - 1 && !found) {
      const n = current + width;
      if (!visited[n] && grid[cy + 1][cx] === 0) {
        visited[n] = 1;
        cameFrom[n] = current;
        if (n === goalIdx) {
          found = true;
        } else {
          queue[tail++] = n;
        }
      }
    }
    // left
    if (cx > 0 && !found) {
      const n = current - 1;
      if (!visited[n] && grid[cy][cx - 1] === 0) {
        visited[n] = 1;
        cameFrom[n] = current;
        if (n === goalIdx) {
          found = true;
        } else {
          queue[tail++] = n;
        }
      }
    }
    // right
    if (cx < width - 1 && !found) {
      const n = current + 1;
      if (!visited[n] && grid[cy][cx + 1] === 0) {
        visited[n] = 1;
        cameFrom[n] = current;
        if (n === goalIdx) {
          found = true;
        } else {
          queue[tail++] = n;
        }
      }
    }
  }

  if (!visited[goalIdx]) return null;

  const path: { x: number; y: number }[] = [];
  let node = goalIdx;
  while (node !== -2) {
    const x = node % width;
    const y = (node - x) / width;
    path.push({ x, y });
    node = cameFrom[node];
  }
  path.reverse();

  return path;
}
