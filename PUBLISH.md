# Publicar Multi Chest Opener

Repositorio: <https://github.com/clawsuit/DRH-Mod-MultiChestOpener>
VersiÃ³n preparada: **0.10.0**

## Antes de etiquetar

- `mod.json` con `version: "0.10.0"`, `api: "1.5"` y `drh: "18"`.
- `README.md` con la zona `<!-- drh:show -->` actualizada.
- `LICENSE` presente.
- `--check-mod` correcto.
- CompilaciÃ³n en staging con `mode: compiled`.
- `backup/` no forma parte del mod; no se versiona.

## Con Git

Desde esta carpeta:

```powershell
git add -A
git commit -m "Multi Chest Opener 0.10.0: bulk abandon, no settings rows, no MAX"
git tag v0.10.0
git push origin main
git push origin v0.10.0
```

El workflow `Release` compila el zip y deja un **draft release** con el zip y la entrada del Ã­ndice.

## Publicar el release

Abre el borrador en GitHub y pulsa **Publish release**. No subas un zip hecho a mano: la entrada lleva
el `size` y el `sha256` del zip que generÃ³ el workflow.

## Enviar al Ã­ndice

```powershell
& "C:\Users\iClaw\AppData\Local\DRH Launcher\DRH-Launcher.exe" --submit-mod "C:\Users\iClaw\Documents\DRH-Mod-MultiChestOpener"
```

Abre el navegador para crear el fork la primera vez y luego la pÃ¡gina del PR. El CI del Ã­ndice descarga
el zip del release y comprueba `size`, `sha256` y la entrada.

## ValidaciÃ³n local opcional

```powershell
$env:PATH = "C:\Program Files\Git\cmd;" + $env:PATH
& "C:\Users\iClaw\AppData\Local\DRH Launcher\DRH-Launcher.exe" --pack-mod `
  "C:\Users\iClaw\Documents\DRH-Mod-MultiChestOpener" `
  "C:\Users\iClaw\Documents\DrhRelease"
```

Genera `multi_chest_opener-0.10.0.zip` y `multi_chest_opener-0.10.0.json`. El zip que se publica es el
del workflow; el JSON del workflow es el que se envÃ­a al Ã­ndice.
