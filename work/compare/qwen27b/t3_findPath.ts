export function findPath(
  grid: number[][],
  start: { x: number; y: number },
  goal: { x: number; y: number }
): { x: number; y: number }[] | null {
  if (!Array.isArray(grid) || grid.length === 0) return null;

  const height = grid.length;
  const firstRow = grid[0];
  if (!Array.isArray(firstRow) || firstRow.length === 0) return null;

  const width = firstRow.length;

  if (
    !Number.isInteger(start.x) ||
    !Number.isInteger(start.y) ||
    !Number.isInteger(goal.x) ||
    !Number.isInteger(goal.y)
  ) {
    return null;
  }

  if (
    start.x < 0 ||
    start.y < 0 ||
    start.x >= width ||
    start.y >= height ||
    goal.x < 0 ||
    goal.y < 0 ||
    goal.x >= width ||
    goal.y >= height
  ) {
    return null;
  }

  if (grid[start.y][start.x] !== 0 || grid[goal.y][goal.x] !== 0) {
    return null;
  }

  if (start.x === goal.x && start.y === goal.y) {
    return [start];
  }

  const total = width * height;
  const visited = new Uint8Array(total);
  const parent = new Int32Array(total);
  parent.fill(-1);

  const queue = new Int32Array(total);
  let head = 0;
  let tail = 0;

  const startIdx = start.y * width + start.x;
  const goalIdx = goal.y * width + goal.x;

  visited[startIdx] = 1;
  queue[tail++] = startIdx;

  while (head < tail) {
    const current = queue[head++];

    if (current === goalIdx) break;

    const x = current % width;
    const y = (current - x) / width;

    if (y > 0) {
      const next = current - width;
      if (!visited[next] && grid[y - 1][x] === 0) {
        visited[next] = 1;
        parent[next] = current;
        queue[tail++] = next;
      }
    }

    if (y + 1 < height) {
      const next = current + width;
      if (!visited[next] && grid[y + 1][x] === 0) {
        visited[next] = 1;
        parent[next] = current;
        queue[tail++] = next;
      }
    }

    if (x > 0) {
      const next = current - 1;
      if (!visited[next] && grid[y][x - 1] === 0) {
        visited[next] = 1;
        parent[next] = current;
        queue[tail++] = next;
      }
    }

    if (x + 1 < width) {
      const next = current + 1;
      if (!visited[next] && grid[y][x + 1] === 0) {
        visited[next] = 1;
        parent[next] = current;
        queue[tail++] = next;
      }
    }
  }

  if (!visited[goalIdx]) {
    return null;
  }

  const path: { x: number; y: number }[] = [];
  let current = goalIdx;

  while (current !== -1) {
    const x = current % width;
    const y = (current - x) / width;
    path.push({ x, y });

    if (current === startIdx) break;

    current = parent[current];
  }

  if (current !== startIdx) {
    return null;
  }

  path.reverse();
  return path;
}
