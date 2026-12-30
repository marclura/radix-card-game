# Build

The project uses **Gulp** with **gulp-stylus** to compile Stylus files to CSS.

## One-shot CSS build
```
cd app
npx gulp css
```

## Build + watch loop
```
cd app
npx gulp
```

Both commands run from the `app/` directory. CSS output goes to `app/src/css/main.css`.