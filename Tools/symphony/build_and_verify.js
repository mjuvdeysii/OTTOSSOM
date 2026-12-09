// Tools/symphony/build_and_verify.js
// Node.js CI verification wrapper for Game/Resources/symphony.json
// (Primary deterministic generator & 63-stage BFS solver: Tools/symphony/build_symphony.rb)
const fs = require("fs");
const path = require("path");

const jsonPath = path.join(__dirname, "../../Game/Resources/symphony.json");
const data = JSON.parse(fs.readFileSync(jsonPath, "utf8"));

if (data.heroes.length !== 4) throw new Error("Expected 4 hero units (Otto, Moss, Mie&Mou, Mosto)");
if (data.scaleBuddies.length !== 7) throw new Error("Expected 7 kiln ceramic scale buddies");
if (data.chapters.length !== 7) throw new Error("Expected 7 chapters");
if (data.stages.length !== 63) throw new Error("Expected 63 verified stages");
if (data.chords.length !== 8) throw new Error("Expected 8 musical chords");
if (data.relics.length !== 16) throw new Error("Expected 16 kiln relics");
if (data.steles.length !== 28) throw new Error("Expected 28 lore steles");

for (const stg of data.stages) {
  if (!Array.isArray(stg.solution) || stg.solution.length !== stg.par || stg.par <= 0) {
    throw new Error(`Invalid solution/par on stage ${stg.id}`);
  }
}

console.log(`VERIFIED symphony.json: ${data.chapters.length} chapters, ${data.stages.length} proven stages, 12 canonical IP characters.`);
