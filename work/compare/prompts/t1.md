Task: Generate 20 game items for a 2D roguelike game. The item ideas should come from the imagination of elementary-school kids: silly, surprising, and fun for all ages. Item names and effect descriptions must be in Korean.

Output a single JSON array of exactly 20 objects. Each object must have exactly these fields:
- "id": string, snake_case English, unique (example: "flying_sock")
- "name": string, Korean, 2 to 12 characters
- "rarity": one of "common", "rare", "epic", "legendary"
- "type": one of "weapon", "armor", "consumable", "pet"
- "effect": string, Korean, one sentence describing what the item does in the game
- "power": integer from 1 to 100
- "price": integer from 10 to 5000

Rules:
- Exactly 20 items. All ids must be unique. All names must be unique.
- Rarity counts: exactly 8 "common", 6 "rare", 4 "epic", 2 "legendary".
- At least 3 items of each type (weapon, armor, consumable, pet).
- Power must increase with rarity: every legendary item must have a higher power than every common item.
- Every legendary item must have a price of at least 2000.

Output only the result, with no explanation.
