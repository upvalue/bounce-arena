# Shattered Stars and Shape Seasons

Two arena shooters where the bullets bounce. Play them at https://upvalue.github.io/bounce-arena/

- [`shattered-stars/`](shattered-stars/): a top-down 3D shooter, made in Godot 4.8. [Play](https://upvalue.github.io/bounce-arena/shattered-stars/) (about a 170 MB download)
- [`shape-seasons/`](shape-seasons/): the 2D game it continues from, made in LÖVE. [Play](https://upvalue.github.io/bounce-arena/shape-seasons/)

Music in both games is by [Eric Skiff](https://ericskiff.com/music/), under CC BY 4.0.

Pushing to `main` publishes both games, using `.github/workflows/deploy.yml`. It builds Shattered Stars, and uses the built copy of Shape Seasons in `shape-seasons/dist/`.
