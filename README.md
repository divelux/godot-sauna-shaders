# Godot Sauna Shaders

Two procedural `canvas_item` shaders for Godot 4, plus a small demo project:

- **Sauna Steam** (`shaders/sauna_steam.gdshader`): a plume of steam rising from hot stones. Domain-warped FBM noise scrolls upward, the plume widens and thins with height, sways, leans in the wind and pulses as if water were ladled onto the stones.
- **Wool Felt** (`shaders/wool_felt.gdshader`): a texture of pressed wool felt, with cloudy density, matted fibres, a few pills and soft relief lighting.

No textures are needed. Both shaders are MIT licensed.

![Sauna Steam, rendered in Godot 4.7.2](previews/sauna-steam.gif)

![Wool Felt, rendered in Godot 4.7.2](previews/wool-felt.png)

The images in `previews/` are real Godot renders (Movie Maker mode, Compatibility renderer), made by `tools/render_previews.sh`. The wall and stove in the steam demo are drawn by a separate demo-only shader (`demo/sauna_backdrop.gdshader`).

## Use the steam shader

1. Copy `shaders/sauna_steam.gdshader` into your project.
2. Add a `ColorRect` over the area above your stove (any colour; the shader replaces it).
3. In the Inspector: Material → New ShaderMaterial → Shader → load `sauna_steam.gdshader`.
4. Set `source_position` to where the stones are, in the rect's UV (0,0 is top-left, 1,1 is bottom-right).
5. Set `aspect_ratio` to the rect's width / height (or attach `demo/fit_aspect.gd` to the parent Control, which keeps it in sync). Leave it at 0 for a full-screen rect.

### Steam parameters

| Group | Parameter | What it does |
|---|---|---|
| Look | `steam_color` | Steam colour; alpha scales the overall opacity |
| Look | `glow_color` | Warm tint near the stones; alpha is the strength (0 = off) |
| Look | `density` | Amount of steam, from none to thick |
| Look | `softness` | Edge softness: low is wispy, high is milky |
| Motion | `rise_speed` | How fast the steam rises |
| Motion | `turbulence` | Strength of the swirling (domain warp) |
| Motion | `sway` | Side-to-side sway of the plume |
| Motion | `wind` | Constant sideways drift, e.g. a draught from the door |
| Motion | `puff_rate` | Pulses of extra steam per second (0 = steady) |
| Shape | `source_position` | Where the steam starts, in UV |
| Shape | `source_width` | Width of the plume at the stones |
| Shape | `spread` | How much wider the plume gets on the way up |
| Shape | `plume_height` | Plume height as a fraction of the rect height |
| Shape | `dissipation` | How quickly the steam thins out with height |
| Shape | `noise_scale` | Size of the swirls (higher = smaller, busier) |
| Shape | `aspect_ratio` | Rect width / height so swirls stay round (0 = use the screen) |
| Shape | `seed` | Different plume with the same settings |

Tips: for a single burst of steam, animate `density` from 0 to about 0.8 and back with a Tween. For a cooler, lighter mist set `glow_color` alpha to 0 and lower `density`. The cost is two FBM lookups for the warp plus two more for the body and the fine detail (5 octaves each), so keep the rect only as large as the plume.

## Use the felt shader

Put `shaders/wool_felt.gdshader` on a `ColorRect`, `Panel`, `Sprite2D` or `TextureRect`. Set `aspect_ratio` to width / height on non-square nodes. To clip the felt to a shape, use a `Sprite2D` or `TextureRect` with a silhouette texture and turn on `use_texture_alpha`.

| Parameter | What it does |
|---|---|
| `base_color`, `fiber_color`, `shadow_color` | Main colour, light fibres on top, darker dense patches |
| `mottling` | How strongly the cloudy density shows |
| `scale` | Texture scale (higher = finer felt) |
| `fiber_length`, `fiber_thickness`, `fiber_amount`, `fiber_layers` | Shape and amount of the matted fibres |
| `pilling`, `pill_size` | Small balls of fibre on worn felt |
| `relief`, `light_direction` | Strength and direction of the fake relief lighting |
| `use_texture_alpha` | Keep the alpha of the node's texture (for silhouettes) |
| `seed` | Different piece of felt with the same settings |

The felt shader is static (it does not use `TIME`), so you can also bake it once into a texture with a `SubViewport` if you need it on many objects.

## Demo project

Open the folder in Godot 4.4 or newer and run it: `demo/steam_demo.tscn` is the main scene, `demo/felt_demo.tscn` shows the felt. The project uses the Compatibility renderer, so it also runs in the browser and on low-end GPUs; the shaders themselves work with every renderer.

Tested with Godot 4.7.2 (official Linux build, Compatibility renderer).

## License

MIT, © 2026 DIVELUX Inc. See [LICENSE](LICENSE).

Made by DIVELUX, a small family brand in Irvine, California that makes handmade wool sauna hats. More free sauna tools: https://diveluxsaunahat.com/pages/sauna-tools
