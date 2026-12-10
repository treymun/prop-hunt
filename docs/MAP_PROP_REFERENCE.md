# Map prop placement and density - reference for map work

Written 2026-12-10 for whoever works on the maps next. Read this before changing any
`_def_<map>()`, `MapDressing` list or scatter rule. It has four parts: what is wrong with the
maps today (measured), what good prop hunt maps and level-design sources say, the rules and
numbers to build to, and a recipe per room type. Section 8 lists the sources and says which
statements are sourced and which are this document's own derivation.

Short version:

1. **The rooms are several times too big.** Props cannot fill a 200 m2 classroom or a 400 m2
   break room, so every map reads as a few objects on a huge floor. Fix scale first.
2. **Furnish in sets and clusters, not by scatter.** A room is a handful of tight groups
   (desk + chair + bin + box) with clear lanes between them, not N props spread evenly.
3. **Every disguise needs look-alikes nearby and a natural empty spot to stand in.** That is
   what makes a room playable for props and readable for hunters.
4. **Far more small clutter.** The current size mix is almost all medium props.

---

## 1. What is wrong today (measured)

Numbers from `tools/hunt_audit.gd` on commit 804d1c0 (1.12.0). "Floor" is the prop-reachable
area. Screenshots of the same state: `C:\PropHuntBoss\mapshots\after5\`.

| Room (map) | Floor now | Real room of this kind | Decoys now | Decoys per 10 m2 walkable |
|---|---|---|---|---|
| Break room (Warehouse) | 331 m2 | 20-40 m2 | 52 | 1.8 |
| Rec room (Warehouse) | 354 m2 | 30-60 m2 | 48 | 1.5 |
| Central aisle (Warehouse) | 1126 m2 | - | 54 | 0.5 |
| Cubicle farm (Office), 12 cubicles | 567 m2 | 80-110 m2 for 12 desks | 64 | 1.5 |
| Conference room (Office) | 145 m2 | 25-40 m2 | 27 | 2.3 |
| Lounge (Office) | 355 m2 | 30-50 m2 | 37 | 1.1 |
| Kitchen (House) | 87 m2 | 10-18 m2 | 41 | 6.6 |
| Bathroom (House) | 59 m2 | 4-8 m2 | 22 | 4.2 |
| Bedroom (House) | 58 m2 | 10-16 m2 | 28 | 6.1 |
| Living room (House) | 94 m2 | 18-30 m2 | 30 | 4.4 |
| Classroom A / B (School) | 209 / 217 m2 | 55-85 m2 for 30 pupils | 47 / 48 | 2.9 / 2.7 |
| Park lawn (Playground) | 2142 m2 | - | 69 | 0.3 |
| East / Front / Back lawn (House) | 266-401 m2 each | - | 5-9 each | 0.1-0.2 |

What the screenshots show, room by room:

- **Classroom B** (`m5_r1.png`): six desks in a room that would hold thirty, each alone on open
  floor. Plus a piano, three globes, two coat racks and a couch - none of which say "classroom".
- **House kitchen** (`m2_r1.png`): a 5 m island in the middle of a hall, a wardrobe, four
  pyramids of cans on worktops. A hider standing anywhere on that checkered floor is obvious.
- **Warehouse rec room** (`m0_r1.png`): one sofa group and a desk in a 20 x 20 m room; most of
  the picture is floorboards.
- **Office break room** (`m1_r3.png`): the best of the four - it has a recognisable group
  (table + chairs + bins + vending machine) - but the groups are 5 m apart and the can stacks
  are again the main clutter.

Patterns behind those pictures:

- **Scale.** Rooms are 3-10x the real floor area. Games do scale rooms up, but by about
  1.2-1.6x on doors and corridors (section 3.1), not by this much.
- **Even spreading.** Wall clutter and room scatter put single props at regular distances
  along walls. Nothing touches anything else, so nothing reads as a group.
- **Size mix.** Audit column tiny/small/med/large: School hallway 0/6/52/4, Office lounge
  0/5/24/8, Warehouse loading bay 0/2/25/9. Almost everything is medium. Real rooms and good
  prop hunt maps are mostly small things around a few large ones.
- **Too few copies.** "types" vs "3+copies": Office reception has 18 prop types but only 3 with
  three or more copies; Supermarket storage has 12 types and 0. A hider who becomes a type with
  one copy in the room is the odd one out the moment a hunter counts.
- **Filler that does not belong.** Can Stack, Cereal Box, Small Box and Watermelon are used as
  generic clutter in kitchens, living rooms and offices.

---

## 2. What the sources say

### Prop hunt games

- **Groups of the same or similar props are the hiding spots.** Epic's Prop Hunt designer tips:
  large groupings of the same or similar props create inconspicuous places to hide and make
  close encounters with hunters more interesting; fill open areas with props that fit the
  theme; balance density against variety. (Epic, Fortnite Prop Hunt tutorial)
- **Shooting a fake must cost the hunter.** Garry's Mod Prop Hunt damages hunters who hit a
  non-player prop; Epic's template uses 3 self-damage per wrong hit, props at 1.2x speed and
  hunters at 0.8x. The cost only matters when there are many plausible fakes in view - on an
  empty floor there is nothing to shoot wrongly. (Facepunch wiki; Epic)
- **Props come from the map.** Call of Duty picks each map's disguise list from objects that
  are already part of that map (mannequins on Nuketown). A disguise that is not standing
  around the map in numbers is a giveaway. (Activision mode primer; Destructoid)
- **What reviewers praise in the best-liked GMod maps** (ph_office, ph_restaurant,
  ph_motel_blacke, ph_gas_station, ph_bank, ph_storage, ph_islandhouse): many distinct rooms,
  more than one floor or sub-level, dense varied clutter ("hundreds of nooks", packed store
  shelves), a clear theme per room, and a size that fits the player count.
- **What they criticise:** maps too large for a small group (ph_gas_station), interiors so
  cramped that some props cannot pass a doorway (ph_islandhouse), rooms with "props scattered
  around" that feel stale (ph_whitehouse).
- **Size fits the group.** ph_office is recommended for small groups because it is not large.
  This game is for a group of friends, so maps should be compact with many rooms rather than
  wide.

### Level design and environment art

- **Cluster, do not spread.** The Level Design Book: group set dressing into related clusters,
  because nearness and similarity make people read objects as one group. Build a cluster by
  placing one piece, then duplicating it and shrinking, rotating and offsetting the copies.
  Keep arrangements asymmetric. Evenly spread objects read as accidental.
- **Busy is fine here.** The same source notes that competitive shooters need clean, quickly
  readable spaces, while hide-and-seek and prop hunt style games tolerate much busier ones.
- **Big shapes first, then small.** Place the large pieces (furniture, shelving, wall items),
  then work down to the smallest clutter. One hero prop marks an important place; do not give
  ordinary objects hero treatment and do not repeat the hero.
- **Metrics.** Level Design Book table: real door 0.91 x 2.03 m -> game door 1.1-1.25 x
  2.2-2.5 m; real minimum hall 1.22 m -> game 1.5-2.0 m; hall at least twice the player width.
  Build at the player's scale and check by walking it, because game scale always feels off.
- **Start from real rooms.** Common practice (Unreal forum advice): copy a real room, block the
  furniture in at real size, walk it, then widen doors and lanes until they feel comfortable.

### Why look-alikes and irregularity matter (visual search research)

Duncan and Humphreys (1989) summarised decades of search experiments in two rules: a target is
harder to find (a) the more it resembles the things around it and (b) the less the things
around it resemble each other. For a prop hunt map:

- (a) means every disguise type needs copies close by, so the hider is one of several.
- (b) means a perfectly regular row or grid works against hiders: twelve identical desks in a
  strict grid make a thirteenth jump out. The same desks with chairs pulled out at different
  angles, a bag here, a missing desk there, hide an extra one.

---

## 3. Rules to build to

These are this document's recommendations, derived from section 2 and from real-room
dimensions. No source publishes "props per square metre" for prop hunt; the targets in 3.4 are
reasoned estimates to be tuned by screenshots and play.

### 3.1 Scale

- Size each room at **1.3-1.5x the real room's width and depth** (about 1.7-2.2x its area).
  That keeps room for the third-person prop camera and for two hunters to pass, and no more.
- Doors at least 1.25 m wide and 2.3 m high. Check that the largest disguise allowed on the map
  fits through every door (the Couch and Picnic Table are 2.0 m long; the Car is not a
  disguise for indoor maps).
- Corridors 2.0-2.5 m wide. School hallways and supermarket main aisles 2.5-3.5 m.
- Ceilings 2.8-3.2 m in homes and offices, 3.5-4.5 m in shops and schools, 6 m+ only in the
  warehouse hall and gym.
- **Keep the footprint, add rooms.** Do not shrink a 48-60 m map to nothing. Turn each oversized
  room into the real room plus its neighbours: the Warehouse 20 x 20 m "break room" becomes a
  break room (7 x 6), kitchenette, locker room, two toilets, a shift office and a corridor.
  More distinct rooms is the first thing the well-liked maps have in common.
- Outdoor space that is only lawn should be backdrop beyond a fence, not play area. Keep the
  playable outdoors to activity zones and the paths joining them (3.6).

Real room sizes to scale from (typical values; furniture figures from the classroom and
interior-design sources in section 8, room sizes are common architectural practice):

| Room | Real size | Build at |
|---|---|---|
| Home kitchen | 3 x 4 m | 4.5 x 5.5 m |
| Living room | 4 x 5.5 m | 5.5 x 7.5 m |
| Bedroom | 3.2 x 4 m | 4.5 x 5.5 m |
| Bathroom | 2 x 3 m | 3 x 4 m |
| Home hallway | 1.0-1.2 m wide | 1.8-2.0 m wide |
| Single garage | 3 x 6 m | 4.5 x 8 m |
| Classroom, 24-30 pupils | 7 x 9 m (55-85 m2) | 9 x 12 m |
| School corridor | 2.4-3 m wide | 3-3.5 m wide |
| Office cubicle | 1.8 x 1.8 m to 2.4 x 2.4 m | 2.4 x 2.4 m, aisles 1.8 m |
| Meeting room, 8-10 seats | 4 x 6 m | 5.5 x 8 m |
| Office break room | 4 x 6 m | 5.5 x 8 m |
| Supermarket aisle | 1.8-2.4 m clear | 2.5-3 m clear |
| Shelf run (gondola) | 0.9 m deep double-sided, 1.4-2.1 m high, 4.5-6 m long | same, 6-8 m long |
| Pallet | 1.2 x 1.0 m | same |
| Pallet rack bay | 2.4-2.7 m wide, 1.1 m deep, 2 pallets per level | same |
| Forklift aisle | 3-3.7 m | 3.5-4 m |

Furniture and clearances (real, use as is): sofa to coffee table 0.35-0.45 m; walkway between
furniture 0.75-0.9 m (use 1.2 m for main lanes in game); dining chair needs 0.6 m behind the
table edge; bed side clearance 0.6 m; kitchen island to counter 0.9-1.2 m; counters 0.6 m deep
and 0.9 m high; pupil desk 0.6-0.75 x 0.45-0.5 m, two-pupil table 1.2-1.5 m long, 0.75-0.9 m
between desk rows, 0.9-1.2 m round the edge of the room.

### 3.2 Three layers, placed in this order

1. **Anchors** - large furniture that defines what the room is and where its zones are: beds,
   sofas, counters, desks, shelving, racks. Against walls or forming islands. 3-8 per room.
2. **Companions** - medium things that belong to an anchor and touch or nearly touch it:
   chairs at a table, bins beside a desk, a hand truck by a pallet stack, a floor lamp by an
   armchair. 2-4 per anchor.
3. **Clutter** - small things on the anchors and on the floor right beside them: boxes, bags,
   books, bottles, buckets, toys, tools. 3-6 per anchor, more on shelving.

Aim for roughly 1 anchor : 3 companions : 5 clutter by count, and for **tiny + small props to
be at least 45% of each room's decoys** (audit size column). Today most rooms are under 25%.

### 3.3 Clusters and lanes

- A cluster is 4-9 props within about 2 m of each other, around one anchor, with members
  10-40 cm apart or touching. Overlap footprints visually (chair tucked under a table, box
  against a shelf leg).
- A room is 3-7 clusters plus the wall line. Leave the lanes between doors empty and at least
  1.2 m wide. Empty lane, full cluster - not thin everywhere.
- **Empty floor test:** indoors, no floor point outside a lane should be more than 2.5 m from
  the nearest prop or furniture. Any larger bare patch needs a cluster, a rug with furniture
  on it, or a smaller room.
- Break any room over about 40 m2 into zones with things 1.4 m or taller (shelves, partitions,
  lockers, racks, a fridge), so a hunter in the doorway cannot clear it in one look.
- Use height: floor, seat (0.45 m), table (0.75 m), counter (0.9 m), shelf (1.2-1.8 m). Put
  clutter on every surface level, and keep every decoy reachable by a hunter's shot.
- One hero prop per room for identity and callouts (the arcade cabinets, the piano in a music
  room, the trophy cabinet). One. Not three globes.

### 3.4 Density targets

Decoys (floor and surface, look-alikes on `PH.LAYER_SHOTS` included) per 10 m2 of walkable
floor, **after** the room has been right-sized:

| Space | Target per 10 m2 | Notes |
|---|---|---|
| Small rooms under 30 m2 (bathroom, store, copy room, kitchen) | 8-12 | a 25 m2 kitchen = 22-30 |
| Medium rooms 30-80 m2 (living room, office, break room) | 6-9 | |
| Classroom, cubicle floor | 7-10 | desks and chairs do most of it |
| Large halls (gym, cafeteria, warehouse floor, shop floor) | 3-5 overall | 8+ inside rows and clusters, lanes empty |
| Corridors | 2-3 | all against the walls, in groups of 2-4 |
| Outdoor activity zones | 2-4 | see 3.6 |

For scale: the best rooms today reach 6-6.6 (House kitchen, Office mail and copy rooms) and
the common value is 1-3. The House kitchen shows that the number alone is not enough - at 6.6
it still looks bare, because the room is 87 m2 and the props line the walls singly.

Total decoys per map will rise if the footprint stays the same. Before raising counts, check
server frame time with smoke scenario D, prefer `shelf_dressing`-style look-alikes for bulk
shelf stock, and treat the 150-220 / 200-330 decoy guards in `tools/smoke_test.ps1` as a
decision for the owner: they must move with a deliberate density change, not be worked around.

### 3.5 Look-alikes, irregularity and vacancies

- **Three or more copies.** Every prop type a player can become on a map should have at least
  3 copies in the same room or the rooms next to it. Target: 60% or more of a room's types in
  the audit's "3+copies" column. One-off props are fine as hero props only.
- **Copies sit together the way they would in life:** boxes in stacks and rows, chairs around
  tables, bins in pairs, crates on pallets, baskets nested by the door.
- **Break the pattern on purpose.** Heavy furniture stays square to the wall (yaw within 5
  degrees). Movable things do not: chairs turned 10-40 degrees and pulled out 20-50 cm, one in
  five clearly out of place; boxes rotated freely and stacked unevenly; one bin on its side;
  rows with a gap. The current rule of "square yaw +-7 degrees" is right for furniture and
  wrong for chairs, boxes, bags, balls and buckets.
- **Leave vacancies.** Each room needs several spots where one more copy would look natural:
  the empty place at a table, the end of a row, the space beside a stack, an unfilled shelf
  bay. Aim for one vacancy per two players the map is meant for, per room.
- **Only what belongs.** Canned goods live on shop shelves and in a pantry cupboard, not in
  pyramids on a kitchen island or a break-room counter. A wardrobe is a bedroom or hall item.
  If a room needs filler, add the right small props (section 5) rather than borrowing from
  another theme.

### 3.6 Outdoors

- Build **activity zones**, each a cluster with its own anchor: picnic spot (table, 2 benches,
  cooler, basket, bin, grill), play area (equipment plus bench row, stroller, bags, toys in the
  sand), garden bed (planter boxes, pots, wheelbarrow, sacks, tools), bike parking, bin store.
- Join zones with paths. Along a path, put a group (bench + bin + lamp, or planter + bench)
  every 6-8 m, alternating sides.
- Open grass with nothing on it should be at most about 15% of the playable outdoor area. The
  rest of the lawn goes outside the fence as scenery.
- Trees, hedges and bushes are the outdoor equivalent of shelving: use them to cut sightlines
  so the whole park cannot be read from one spot.

### 3.7 Circulation and fairness

- Every room keeps two ways in where the building allows it, and a clear 1.2 m lane between
  its doors.
- Clutter hugs walls and anchors. Nothing sits alone in the middle of a lane.
- Every hiding place must be reachable and visible for a hunter (audit: no "out of reach"
  decoys except top-shelf stock, pockets of 1-4 cells at most).
- No prop-only routes to places above 3.8 m (the audit lists eight such climbs on the House's
  upper floor, around x -1, z 0).

---

## 4. Room recipes

Counts are decoys for a right-sized room. Props named exist in `PropLibrary` unless marked
(new). "x3" means three copies.

### School

- **Classroom (9 x 12 m, about 90 decoys):** 12-14 School Desks as two-pupil tables in 3
  columns x 4-5 rows facing the board, 0.9 m between rows, 1.2 m aisles between columns; 24-28
  School Chairs, a third of them turned or pulled out, two missing; Book Bags beside 8-10
  desks; Textbook Stacks and Pencil Cups on a third of the desks. Teacher's corner: desk
  (block), Office Chair, Computer Monitor, Trash Can, Recycle Bin, Globe x1. Back wall:
  2 Bookshelves, Cabinet, cubby shelf with 6 more Book Bags, Art Easel or Projector Cart.
  No piano, couch or coat racks.
- **Hallway (3.2 m wide):** Lockers in unbroken runs of 6-10 with gaps for doors; between runs a
  Water Fountain, Trash Can + Recycle Bin pair, Trophy Cabinet (once), bench with Book Bags and
  a Sports Bag, Wet Floor Sign + Mop Bucket (once).
- **Cafeteria:** 6-8 tables in two rows, each with 4-6 chairs or stools and 1-3 Lunch Trays;
  serving counter with tray stack, Milk Crates, Juice Bottles; bin station of 3; Vending
  Machines x2 together.
- **Gym:** equipment corner (Gym Mats stacked x5, Ball Cart x2, loose Basketballs x6, Hurdles
  in a row x4), bench row with Sports Bags x5 and water (Water Pack), open court in the middle.
- **Staff room:** sofa group (Couch, Armchair x2, Coffee Table), kitchenette (counter block,
  Coffee Maker, Microwave, Mini Fridge, Kitchen Sink), table with 6 chairs, pigeon-hole shelf,
  Copier + Archive Boxes x4.

### Office

- **Cubicle floor:** 2.4 m cubicles in back-to-back rows, 1.8 m aisles. Per cubicle: desk
  block, Office Chair, Computer Monitor, then two or three of Trash Can, Archive Box, Desk Fan,
  Pencil Cup, Book Bag, Potted Flower. Vary which. Leave one cubicle half-empty with boxes
  (someone moving out) and one chair parked in the aisle. Row ends: Printer on a Cabinet,
  Recycle Bin pair, Water Cooler, Potted Plant.
- **Meeting room (5.5 x 8 m):** one long table, 8-10 Office Chairs (two pushed back), TV on
  the end wall, Flipchart, Cabinet with Coffee Maker and cups, Potted Plant x2, Trash Can.
- **Break room (5.5 x 8 m):** counter run with Kitchen Sink, Microwave, Coffee Maker, Fridge at
  the end; 2 small tables with 3-4 chairs each; Vending Machine + Water Cooler side by side;
  bin trio; Water Packs and a Soda Crate under the counter.
- **Storage / mail / copy rooms (3-4 x 5 m each):** shelving on two walls, Archive Boxes and
  Cardboard Boxes in stacks of 2-4 on the floor in front, Hand Truck, Step Ladder, Copier,
  Shredder, Recycle Bin. These should be the densest rooms on the map (10-12 per 10 m2).
- **Server room:** Server Racks in two rows of 4-5 with a 1.2 m cold aisle, Tool Cart, Cable
  Spool x2, Cardboard Boxes x3, Step Ladder, Fire Extinguisher.
- **Reception / lounge:** desk + chair + monitor, waiting group (Couch, Armchair x2, Coffee
  Table, Floor Lamp, Potted Plant x2), Coat Rack + Umbrella Stand by the door.

### House

- **Kitchen (4.5 x 5.5 m, 25-30 decoys):** L-shaped counter on two walls with Stove, Kitchen
  Sink, Fridge at one end; on the counter Microwave, Coffee Maker, Bread Loaf, Juice Bottles;
  small table with 3-4 Wooden Chairs or a 1.6 m island with 2 Stools - not both; Trash Can +
  Recycle Bin; Mop Bucket and Vacuum in a corner; Potted Flower on the sill.
- **Living room (5.5 x 7.5 m):** Couch facing TV on a low cabinet, Armchair x2 at angles,
  Coffee Table on a Rug, Floor Lamp behind an armchair, Bookshelf x2, Potted Plant x2, Dog Bed,
  Guitar Stand, Toy Chest with Teddy Bear and Beach Ball beside it.
- **Bedroom (4.5 x 5.5 m):** Bed with a Nightstand each side (Table Lamp on each), Wardrobe,
  Dresser with Floor Mirror, Laundry Basket, Sports Bag or Book Bag on the floor, Armchair
  with clothes, Rug.
- **Bathroom (3 x 4 m):** Bathtub, Toilet, Sink, Washing Machine, Laundry Basket, Toilet Paper
  x3, Detergent Jug x2, Trash Can, Mop Bucket.
- **Garage (4.5 x 8 m, or double with the Car):** Workbench, Tool Cart, shelving with Paint
  Buckets x4 and Toolboxes x2, Tires x4 stacked, Bicycle x2, Step Ladder, Cardboard Boxes x6
  in stacks, Barrel, Gas Cylinder, Cooler, Wheelbarrow.
- **Garden:** patio set (table, 4 chairs, Barbecue, Cooler), potting corner (Planter Box x2,
  Flower Pot x5, Sack Pile, Wheelbarrow), bins by the gate, Lawn Gnome x3 in a bed.

### Supermarket

- Shelf runs 6-8 m long, 2.5-3 m clear aisles, end caps at both ends of every run (Soda Crates,
  Water Packs, a Can Stack display - this is where can stacks belong).
- In the aisles: an abandoned Shopping Cart every second aisle, Shopping Baskets, a restocking
  group (Hand Truck + Cardboard Boxes x4 + Milk Crates) in two aisles, Wet Floor Sign + Mop
  Bucket in one.
- Produce: Fruit Bins in a block of 6-8, Produce Crates stacked beside them, Watermelons in a
  bin and three on the floor, Produce Scale.
- Checkout: 3-4 lanes each with Cash Register, basket stack, Chip Bags rack; cart corral of
  6-8 Shopping Carts nested by the entrance.
- Stock room: racks, Pallet Stacks, Cardboard Boxes in blocks of 6-9, Pallet Jack, Hand Truck,
  Milk Crates x8. Densest room on the map.

### Warehouse

- Main hall: pallet racks in rows with 3.5-4 m aisles; floor stock in marked blocks (Pallet
  Stack with Crates / Cardboard Boxes / Barrels on it, 4-6 blocks per bay); a staging area by
  the dock with mixed pallets, Pallet Jack x2, Hand Truck x3, Road Barriers; Forklift x1-2.
  No bare 20 m floor.
- Split the side rooms: break room, kitchenette, lockers (Locker runs, bench, Sports Bags),
  shift office (desks, Filing Cabinets, Archive Boxes), tool crib (Workbench, Tool Cart x2,
  Toolboxes x4, Gas Cylinders x3), toilets, rec corner (arcade pair, sofa group).

### Playground

- Zones: play equipment with sand (Sand Pails, Beach Balls, Tricycles, Scooters, Skateboards
  left lying), parents' bench row (Benches x3, Strollers x3, Coolers, Picnic Baskets, bags),
  two picnic spots, garden beds, sports court (Ball Cart, Basketballs x5, Sports Bags, Water
  Packs, Bench), duck pond edge (Benches, Rubber Ducks, Bird Bath), maintenance yard
  (Dumpster, Wheelbarrow, Sack Piles, Barrels, Tool Cart), entrance (Bike Rack with Bicycles
  x4, bins, Park Lamp).
- Shrink or fence off most of the 2100 m2 park lawn.

---

## 5. Props worth adding

The library has 145 props and few are small. These are the everyday small objects that make
rooms look lived-in and give hiders the hardest-to-hit disguises. Add them through
`PropLibrary` as usual (append only), 3+ copies wherever used:

- Home / office: mug, water bottle, book, book pile, laptop, keyboard, desk phone, paper tray,
  binder row, cushion, pillow, shoe pair, slippers, towel stack, soap bottle, toaster, kettle,
  cooking pot, frying pan, plate stack, fruit bowl, small waste bin, desk lamp, wall clock on a
  shelf, picture frame, vase, candle.
- School: backpack variants, lunchbox, binder, pencil case, ball varieties, traffic cone.
- Shop / warehouse: traffic cone, bucket, broom, shrink-wrapped box, tape gun, hard hat,
  clipboard, small parcel, plastic tote, jerry can, paint tin, safety sign.
- Outdoor: football, frisbee, watering can, garden hose reel, plant pot sizes, kids' bucket and
  spade, bird feeder, picnic blanket with items.

---

## 6. How to check a room

1. `tools/map_plan.gd` - the plan should show clusters and empty lanes, not an even dot field.
2. `tools/hunt_audit.gd` - per room: density in the 3.4 range, 3+copies at 60% of types or
   more, tiny+small at 45% or more, no new out-of-reach decoys, pockets 1-4 cells.
3. Screenshots **from each doorway at hunter eye height (y about 1.6 m, pitch 0 to -8)**, not
   only the 2.3 m, -18 degree overview used so far. Ask of each picture:
   - Does bare floor take up less than about a third of the floor area in view?
   - Can I name the room in one second from the furniture alone?
   - Can I count at least 15 objects a hider could be, in at least 3 groups?
   - If one more chair / box / bin stood in this picture, where would it go unnoticed? If there
     is no answer, the room needs vacancies and irregularity (3.5).
   - Is anything in view that would not be in this room in real life?
4. `tools/dress_check.gd` must still print `DRESS CHECK: 0 problems`, and the smoke test must
   pass.
5. Do one room completely and compare before/after screenshots before rolling the approach out
   to a whole map. The classroom is the best first test: the recipe is unambiguous.

---

## 7. Suggested order of work

1. School classrooms and hallway (clearest recipes, biggest visible gain).
2. House (smallest rooms, every room type is familiar).
3. Office cubicle floor and side rooms.
4. Supermarket aisles and stock room.
5. Warehouse (needs the side rooms split up).
6. Playground and the House lawns (zones, fences, less lawn).

One map per pass, as with the earlier level redesigns.

---

## 8. Sources

Sourced statements:

- Epic Games, "Design a Prop Hunt game in Fortnite Creative" - designer tips on grouping
  similar props, filling open areas, density vs variety; template values (self-damage 3, prop
  speed 1.2x, hunter 0.8x, 30 s hide time).
  https://dev.epicgames.com/documentation/en-us/fortnite/design-a-prop-hunt-game-in-fortnite-creative
- Facepunch wiki, Prop Hunt gamemode - hunters are damaged for hitting non-player props.
  https://wiki.facepunch.com/gmod/gamemodes/PropHunt
- The Level Design Book, Environment art - clustering, readability (prop hunt tolerates busy
  spaces), hero props, big-to-small process. https://book.leveldesignbook.com/process/env-art
- The Level Design Book, Metrics - door, hall, wall and player sizes for Unity / Unreal /
  Source against real life. https://book.leveldesignbook.com/process/blockout/metrics
- Map reviews (what is praised and criticised in GMod Prop Hunt maps):
  https://www.gamersdecide.com/articles/garrys-mod-best-prop-hunt-maps ,
  https://atomicnetworks.co/blog/7-gmod-prop-hunt-maps-you-should-try-2023 ,
  https://irongamer.wordpress.com/2018/04/25/best-prop-hunt-maps-in-garrys-mod/
  (these pages also carry screenshots of the maps - useful visual reference for density)
- Steam Workshop collection of Prop Hunt maps (screenshots of many maps):
  https://steamcommunity.com/sharedfiles/filedetails/?id=1908318520
- Activision, Prop Hunt mode primer (props tailored to each map):
  https://blog.activision.com/call-of-duty/2019-05/Mode-Spotlight-A-Proper-Primer-on-Prop-Hunt-in-Call-of-Duty-Black-Ops-4
  and Destructoid's Black Ops 6 guide:
  https://www.destructoid.com/black-ops-6-prop-hunt-guide-how-to-play-and-all-available-maps/
- Classroom sizes, desk sizes and clearances:
  https://www.dimensions.com/element/classroom-layout-clearances ,
  https://www.dimensions.com/element/classroom-rows-4x4
- Furniture clearances at home:
  https://www.homesandgardens.com/interior-design/living-rooms/a-guide-to-living-room-clearances-measurements-and-spacing ,
  https://www.apartmenttherapy.com/dimensions-to-follow-proper-furniture-spacing-basics-149156
- Shop shelving and aisles: https://txstorefixtures.com/gondola-shelving-buying-guide/ ,
  https://www.storesupply.com/customer-connection/store-aisle-planning-traffic-flow-guide
- Pallet racking (pallet 48 x 40 in, 96 in beams, 42 in frames):
  https://en.wikipedia.org/wiki/Pallet_racking
- Office space per person:
  https://www.officefurniture2go.com/content/pdfs/OF2go_Desk_Space_Planning_Top10_QA.pdf
- Visual search: Duncan, J. and Humphreys, G. W. (1989), "Visual search and stimulus
  similarity", Psychological Review 96(3). Summary of the two similarity rules in
  https://pmc.ncbi.nlm.nih.gov/articles/PMC3772746
- Unreal forum thread on sizing rooms from real dimensions:
  https://forums.unrealengine.com/t/ue5-8-recommended-room-and-living-room-dimensions-for-a-first-person-horror-game/2764845

This document's own derivation (not found in any source; tune by screenshots and play):
the 1.3-1.5x room scale, the density targets in 3.4, the 1 : 3 : 5 layer ratio, the 45% small
share, the 60% three-copies target, the 2.5 m empty-floor test, the vacancy count, the yaw
ranges, the 15% open-lawn cap, the room recipes and the prop wish list. Typical home, garage,
cubicle, meeting-room and forklift-aisle sizes are common practice figures, not taken from a
fetched page.

Looked for and not found: a published prop hunt mapping guide with prop counts or densities,
and developer write-ups on map design from Witch It, Midnight Ghost Hunt or Propnight.
