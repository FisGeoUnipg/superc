#!/bin/bash
# create_banner.sh
# Genera banner.html, la striscia "In evidenza" della home.
#
# Pesca le prime righe di eventi/lista_eventi.txt e di
# risultati_progetti/lista_eventi.txt. "Primo della lista" vuol dire
# "piu' recente": le date in quelle liste sono testo libero (19 Nov 2026,
# ma anche 2026 oppure Feb-Apr 2024) e non si possono ordinare in modo
# affidabile, quindi ci si affida all'ordine in cui sono scritte.
# Aggiungendo una voce in cima alla lista, quella entra nel banner.
#
# Attenzione: le due liste hanno i campi in ordine DIVERSO.
#   eventi              img ~ titolo ~ data    ~ link
#   risultati_progetti  img ~ titolo ~ link    ~ hashtag
#
# Da lanciare dentro static-html-directory:  bash create_banner.sh

OUTPUT_FILE="banner.html"
N_EVENTI=2
N_RISULTATI=2

# I percorsi nelle liste sono relativi alla cartella della lista, mentre
# banner.html sta nella radice del sito: vanno quindi riscritti.
# Es. da eventi/: "../news/x.html" -> "news/x.html", "foo.pdf" -> "eventi/foo.pdf".
# Gli indirizzi assoluti restano come sono.
risolvi() {
    local base="$1" p="$2"
    case "$p" in
        http://*|https://*|mailto:*) printf '%s' "$p" ;;
        *) printf '%s' "$base/$p" | sed -e ':a' -e 's|[^/][^/]*/\.\./||' -e 'ta' ;;
    esac
}

# & va scritto &amp; perche' l'HTML sia valido (compare nelle query string).
esc() { printf '%s' "$1" | sed -e 's|&|\&amp;|g' -e 's|<|\&lt;|g' -e 's|>|\&gt;|g'; }

# Stampa una card. $1 base, $2 etichetta, $3 img, $4 titolo, $5 link,
# $6 testo del badge, $7 classe extra del badge ("tag" per i risultati).
card() {
    local base="$1" tipo="$2" img="$3" titolo="$4" link="$5" meta="$6" cls="$7"
    local img_r link_r
    img_r=$(risolvi "$base" "$img")
    link_r=$(risolvi "$base" "$link")
    cat <<EOF
      <a class="card" href="$(esc "$link_r")" target="_blank">
        <img src="$(esc "$img_r")" alt="$(esc "$titolo")" loading="lazy">
        <div class="body">
          <span class="tipo">$(esc "$tipo")</span>
          <span class="titolo">$(esc "$titolo")</span>
          <span class="meta $cls">$(esc "$meta")</span>
        </div>
      </a>
EOF
}

rm -f "$OUTPUT_FILE"

cat <<'EOF' >> "$OUTPUT_FILE"
<!doctype html>
<!-- Generato da create_banner.sh: non modificare a mano.
     Per cambiare i contenuti si modificano le due lista_eventi.txt,
     per cambiare l'aspetto si modifica banner.css. -->
<html lang="it">
<head>
  <meta charset="UTF-8">
  <title>In evidenza</title>
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <link href="https://fonts.googleapis.com/css?family=Open+Sans:400,600,300" rel="stylesheet" type="text/css">
  <link rel="stylesheet" href="banner.css">
</head>
<body>

  <div class="banner-head">
    <h2>In evidenza</h2>
    <div class="links">
      <a href="eventi.html" target="_top">Tutti gli eventi</a>
      <a href="risultati_progetti.html" target="_top">Tutti i risultati</a>
    </div>
  </div>

  <div class="cards">
EOF

# --- eventi: img ~ titolo ~ data ~ link ---
head -n "$N_EVENTI" eventi/lista_eventi.txt | while IFS='~' read -r img titolo data link; do
    [ -z "$img" ] && continue
    card "eventi" "Evento" "$img" "$titolo" "$link" "$data" "" >> "$OUTPUT_FILE"
    echo "  evento:    $titolo"
done

# --- risultati: img ~ titolo ~ link ~ hashtag (ordine diverso!) ---
head -n "$N_RISULTATI" risultati_progetti/lista_eventi.txt | while IFS='~' read -r img titolo link tag; do
    [ -z "$img" ] && continue
    card "risultati_progetti" "Risultato" "$img" "$titolo" "$link" "$tag" "tag" >> "$OUTPUT_FILE"
    echo "  risultato: $titolo"
done

cat <<'EOF' >> "$OUTPUT_FILE"
  </div>

</body>
</html>
EOF

echo "File $OUTPUT_FILE creato con successo!"
