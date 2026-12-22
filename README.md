# Dragon Simulator

![Dragon Simulator Cover](artwork/dragon-simulator-cover-real.jpg)

A first person open world dragon flight simulator built in **Godot 4.3** for desktop and mobile browsers. Soar high over iconic city skylines or swoop low along glowing avenues, bridges, parks and waterfronts across **London**, **New York** and **Tokyo**.

---

## Three Open World City Zones

### England — London
Golden sunset over the River Thames featuring **Big Ben and the Houses of Parliament**, the rotating **London Eye**, **Tower Bridge**, **The Shard**, **The Gherkin and Canary Wharf**, **St James's Park and Hyde Park**, river cruisers, glowing embankment street lamps and live traffic along the Thames.

![London Skyline](screenshots/london_v2.png)
![London Low Altitude Swoop](screenshots/london_low_v2.png)

### America — New York
Golden hour twilight over Manhattan featuring the **Statue of Liberty**, **One World Trade Center**, **Brooklyn Bridge**, **Empire State Building**, **Chrysler Building**, **Central Park**, harbour ferries and traffic streams gliding along the avenues.

![New York Twilight](screenshots/newyork_v2.png)

### Japan — Tokyo
Electric neon dusk beneath snow capped **Mount Fuji** featuring **Tokyo Tower**, **Tokyo Skytree**, **Senso-ji Red Pagoda and Torii Gate**, blooming **sakura cherry blossom parks**, **Rainbow Bridge**, Tokyo Bay ferries and neon lit skyscrapers.

![Tokyo Neon Dusk](screenshots/tokyo_v2.png)

---

## Gameplay and Features

- **First Person Dragon Flight** with sculpted reptilian snout, glowing nostrils, curved twin horns, articulated sweeping wings, dynamic FOV kick and radial wind speed streaks during dives and boosts.
- **Dragon Fire Breath and Sonic Roar** with recharging stamina, glowing volumetric style flame shader, firelight reflection across scales and procedural audio.
- **Optional Open World Exploration** with 24 glowing **Dragon Orbs**, 5 discoverable **Iconic Landmarks**, 6 golden **Sky Rings**, rising **Thermal Updrafts** and ignitable **Sky Lanterns** in every city.
- **Living City Atmosphere** with procedural urban road grids, lane markings, crosswalks, glowing street lamps, animated moving headlight and taillight traffic streams, moving river and harbour boats, lush parks and rooftop details.
- **Desktop and Mobile Touch Ready** with automatic touchscreen detection, responsive virtual thumbstick, circular **FLAP**, **FIRE**, **BOOST** and **ROAR** buttons, plus a quick **ZONES** switcher.

![Mobile Touch Controls](screenshots/mobile_v2.png)

---

## Controls

| Action | Desktop | Mobile and Touch |
| --- | --- | --- |
| Steer and Bank | Mouse / WASD / Arrow keys | Left virtual thumbstick |
| Wing Flap | Space | **FLAP** button |
| Dive and Speed Boost | Shift | Hold **BOOST** button |
| Dragon Fire Breath | Left Click / F | Hold **FIRE** button |
| Dragon Roar | R | **ROAR** button |
| Switch City Zone | 1 / 2 / 3 / M / Esc | **ZONES** button |
| Hide HUD Hints | H | Automatic in touch mode |

---

## Built for Smooth Performance

Engineered with Godot 4.3 **GL Compatibility** and a single threaded **WebGL2** export pipeline for smooth frame rates on older laptops and mobile phones. All 13 shaders are custom lightweight unshaded GLSL shaders pre warmed at startup, with MultiMeshInstance3D batching and merged ArrayMesh architecture keeping draw calls minimal.
