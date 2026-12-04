# Mina’s World

A cozy Godot game with a town notebook, avatar creator, park garden, and paintable mural wall. The browser edition adds Gnomos, a guided English/Japanese feedback chat with a private batch-review inbox.

- **game/** contains the Godot 4.7 project and its source assets.
- **web/** contains the Gnomos browser UI, Vercel feedback API, and deployment configuration.
- **scripts/build-web.mjs** exports the game and combines it with the web UI.

## Run the game

Open `game/project.godot` in Godot 4.7 and press **F5**. Desktop controls and iPad export notes are in [the game README](game/README.md).

## Build the browser edition

Install the matching Godot Web export templates and run `node scripts/build-web.mjs` from the repository root. Set `GODOT` to the Godot executable if it is outside PATH. The optional `GODOT_WEB_TEMPLATE` variable accepts an absolute path to a matching single-threaded release template ZIP. The script generates `web/public/`.

To deploy, use the linked Mina’s World Vercel project with `web/` as the CLI working directory and deploy the generated files after building locally. The Vercel configuration serves `web/public/` and deploys `web/api/feedback.js`.

The feedback API requires a connected **private Vercel Blob store**. Kids can send notes without a code; each note is stored as a ticket. Opening the review inbox and approving tickets still requires the `MINA_REVIEW_KEY` environment variable. Keep that key in Vercel project settings. The game is at [minas-world-rust.vercel.app](https://minas-world-rust.vercel.app/) and the review inbox is at [review.html](https://minas-world-rust.vercel.app/review.html).

The repository excludes deploy credentials, local saves, generated exports, import caches, and installed dependencies.

The GitHub repository is connected to the existing Vercel project. A push to `main` builds the pinned Godot Web export on Vercel and updates the same production URL when the deployment succeeds. Other branches do not update production.
