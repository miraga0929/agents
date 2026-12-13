```lua
return {
  {
    name = "Backyard",
    map = {
      "S....T....T.....",
      ".F..F....F..F...",
      "................",
      "..T.BB..........",
      "......H.........",
      ".....T..........",
      "................",
      "..T.B.......T...",
      "................",
      "T..............T",
    },
    cats = {},
    missions = {
      { kind = "bones" },
      { kind = "home" },
    },
  },
  {
    name = "Flower Park",
    map = {
      "LLL...LLL...LLL.",
      "...B....B.P.....",
      "..T..FFFF..T....",
      ".............O..",
      "S..............H",
      "................",
      "....T..FFFF..T..",
      ".....B....B..P..",
      "LLL...LLL...LLL.",
      "................",
    },
    cats = {
      { col = 2, row = 6, axis = "x", range = 4, speed = 90 },
    },
    missions = {
      { kind = "bones" },
      { kind = "ball" },
      { kind = "no_flowers" },
      { kind = "home" },
    },
  },
  {
    name = "Busy Garden",
    map = {
      "S.....T....T..L.",
      ".F.F.F..F.F.F...",
      ".......O........",
      "...P...BB...P...",
      ".......T........",
      "..T....FF....T..",
      "..B.........B...",
      "...P...B....P...",
      "L.......L.......",
      ".L...T....T....H",
    },
    cats = {
      { col = 2, row = 3, axis = "x", range = 5, speed = 100 },
      { col = 5, row = 7, axis = "x", range = 6, speed = 120 },
      { col = 10, row = 9, axis = "x", range = 4, speed = 90 },
    },
    missions = {
      { kind = "bones" },
      { kind = "ball" },
      { kind = "no_hit" },
      { kind = "home" },
    },
  },
}
```