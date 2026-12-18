# Android release — keystore (etapa segura, ainda não feita)

Estado 2026-12-18: só existe APK **debug**, assinado com a
debug.keystore padrão do Android (senha pública "android"). Serve
para instalar e testar no S24. **Não serve para Google Play** e
não deve ser distribuído como release.

## O que falta para release (decisão do Marcelo)
1. Criar a keystore de release **uma única vez**, com senha
   escolhida pelo Marcelo (nunca inventada nem escrita no repo):
   ```
   keytool -genkeypair -keystore lume-release.keystore \
     -alias lume -keyalg RSA -keysize 2048 -validity 10000
   ```
   O keytool pede as senhas no terminal; elas não ficam em
   nenhum ficheiro do projeto.
2. Guardar **cópia da keystore + senhas fora desta máquina**
   (gestor de senhas / disco externo). Perder a keystore =
   nunca mais atualizar o mesmo app na Play Store.
3. Nunca commitar `*.keystore` (já está no .gitignore) nem
   senhas em texto. No CI, a keystore entra como secret do
   GitHub Actions (base64) e as senhas como secrets separados,
   só quando houver conta Play e decisão de publicar.
4. Release para Play é **AAB com Gradle build** (preset
   separado), `version/code` a subir a cada upload.
5. Pacote atual: `com.marceloperes.lume`, nome "LUME",
   version/code 1, version/name 0.1.0. Mudar o pacote depois
   de publicar não é possível; confirmar antes da Play.

## Save
`config/name` continua "Ilha de Aurora" de propósito: a pasta
`user://` deriva dele, e mudar sem migração auditada esconde
save/settings antigos. O nome visível do app é "LUME" pelo
preset (`package/name`), sem tocar no save.
