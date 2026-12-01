#!/bin/bash
# create_aree.sh
# Genera aree/<area>.html: le card di notizie, eventi e pubblicazioni
# di ciascuna delle 4 aree, incluse con un <object> sotto "I risultati
# ottenuti" in rc.html, fotoni.html, onde_gravitazionali.html e
# planetologia.html.
#
# Da dove prende i contenuti:
#   notizie       risultati_progetti/lista_eventi.txt, in base all'hashtag
#                 (img ~ titolo ~ link ~ hashtag)
#   eventi        eventi/lista_eventi.txt (img ~ titolo ~ data ~ link),
#                 solo quelli assegnati in aree/assegnazioni.txt
#   pubblicazioni i file in pubblicazioni/, nell'ordine in cui compaiono
#                 in pubblicazioni.html, solo quelli assegnati
#
# Le voci escono nell'ordine delle liste originali (dal piu' recente),
# quindi non serve riordinare nulla a mano.
#
# Quando aggiungi un evento o una pubblicazione, assegnalo a un'area in
# aree/assegnazioni.txt e rilancia lo script. Per un risultato basta
# l'hashtag giusto.
#
# Da lanciare dentro static-html-directory:  bash create_aree.sh

AREE="rc fotoni onde_gravitazionali planetologia"
ASSEGNAZIONI="aree/assegnazioni.txt"

# Hashtag dei risultati -> area
area_di_tag() {
    case "$1" in
        '#RaggiCosmici')       echo rc ;;
        '#Fotoni')             echo fotoni ;;
        '#OndeGravitazionali') echo onde_gravitazionali ;;
        '#Planetologia')       echo planetologia ;;
    esac
}

# Percorso di una lista -> percorso visto da aree/. Gli indirizzi
# assoluti restano come sono, gli altri passano dalla radice del sito.
# Es. base "eventi", "../news/x.html" -> "../news/x.html"; "foo.pdf" -> "../eventi/foo.pdf"
risolvi() {
    local base="$1" p="$2"
    case "$p" in
        '') printf '' ;;
        http://*|https://*|mailto:*) printf '%s' "$p" ;;
        *) printf '../%s' "$(printf '%s' "$base/$p" | sed -e ':a' -e 's|[^/][^/]*/\.\./||' -e 'ta')" ;;
    esac
}

# I link esterni si aprono in una nuova scheda, quelli interni al posto
# della pagina (target _top, altrimenti si aprirebbero dentro l'<object>).
target() {
    case "$1" in http://*|https://*) echo _blank ;; *) echo _top ;; esac
}

esc() { printf '%s' "$1" | sed -e 's|&|\&amp;|g' -e 's|<|\&lt;|g' -e 's|>|\&gt;|g'; }
trim() { printf '%s' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }

assegnato() { grep -Fxq "$1" "$ASSEGNAZIONI"; }

# Card con immagine (notizie ed eventi).
# $1 tipo, $2 img, $3 titolo, $4 link, $5 badge, $6 classe del badge
card() {
    local tipo="$1" img="$2" titolo="$3" link="$4" meta="$5" cls="$6"
    cat <<CARD
      <a class="card" href="$(esc "$link")" target="$(target "$link")">
        <img src="$(esc "$img")" alt="$(esc "$titolo")" loading="lazy">
        <div class="body">
          <span class="tipo">$(esc "$tipo")</span>
          <span class="titolo">$(esc "$titolo")</span>
          <span class="meta $cls">$(esc "$meta")</span>
        </div>
      </a>
CARD
}

# Le pubblicazioni sono pagine HTML di una voce sola: se ne estraggono
# data, titolo, autori, rivista e link. Il file viene prima messo su
# una riga sola.
campo_pub() {
    local file="$1" cosa="$2" t
    t=$(tr '\r\n\t' '   ' < "$file" | sed 's/  */ /g')
    case "$cosa" in
        data)    printf '%s' "$t" | sed -n 's/.*id="date_risultati"[^>]*>\([^<]*\)<div[^>]*>\([^<]*\)<.*/\1 \2/p' ;;
        titolo)  printf '%s' "$t" | sed -n 's/.*<\/div> *<\/div> *<p[^>]*>\([^<]*\)<\/p>.*/\1/p' ;;
        autori)  printf '%s' "$t" | sed -n 's/.*<hnews>\([^<]*\)<[bB][rR]>.*/\1/p' ;;
        link)    printf '%s' "$t" | sed -n 's/.*<hnews>[^<]*<[bB][rR]> *<a [^>]*href="\([^"]*\)".*/\1/p' ;;
        rivista) printf '%s' "$t" | sed -n 's/.*<hnews>[^<]*<[bB][rR]> *<a [^>]*>\([^<]*\)<.*/\1/p' ;;
    esac
}

# "25 MAGGIO 2023" -> "25 Mag 2023"
data_breve() {
    printf '%s' "$1" | sed -e 's/GENNAIO/Gen/;s/FEBBRAIO/Feb/;s/MARZO/Mar/;s/APRILE/Apr/;s/MAGGIO/Mag/;s/GIUGNO/Giu/' \
                           -e 's/LUGLIO/Lug/;s/AGOSTO/Ago/;s/SETTEMBRE/Set/;s/OTTOBRE/Ott/;s/NOVEMBRE/Nov/;s/DICEMBRE/Dic/'
}

# Liste di autori lunghe: si tiene il primo e si aggiunge "et al.".
# Due formati nelle pagine: "Rossi M.;Bianchi G.;..." e
# "Rossi, M., Bianchi, G., ...".
autori_brevi() {
    local a; a=$(trim "$1")
    case "$a" in
        *et\ al*) printf '%s' "$a" ;;
        *";"*";"*) printf '%s et al.' "$(printf '%s' "$a" | cut -d';' -f1)" ;;
        *,*,*,*,*) printf '%s et al.' "$(printf '%s' "$a" | cut -d',' -f1-2)" ;;
        *) printf '%s' "$a" ;;
    esac
}

card_pub() {
    local file="$1" data titolo autori link rivista apri chiudi
    data=$(data_breve "$(trim "$(campo_pub "$file" data)")" | sed 's/  */ /g')
    titolo=$(trim "$(campo_pub "$file" titolo)")
    autori=$(autori_brevi "$(campo_pub "$file" autori)")
    link=$(trim "$(campo_pub "$file" link)")
    rivista=$(trim "$(campo_pub "$file" rivista)")
    # Senza link (es. articoli in submission) la card non e' cliccabile.
    if [ -n "$link" ]; then
        apri="<a class=\"card pub\" href=\"$(esc "$link")\" target=\"_blank\">"; chiudi="</a>"
    else
        apri="<div class=\"card pub\">"; chiudi="</div>"
    fi
    cat <<CARD
      $apri
        <div class="body">
          <span class="tipo">Pubblicazione</span>
          <span class="titolo">$(esc "$titolo")</span>
          <span class="autori">$(esc "$autori")</span>
          <span class="rivista">$(esc "$rivista")</span>
          <span class="meta">$(esc "$data")</span>
        </div>
      $chiudi
CARD
}

# Ordine delle pubblicazioni = ordine in pubblicazioni.html
lista_pub() {
    grep -o 'data="pubblicazioni/[^"]*"' pubblicazioni.html | sed 's|data="pubblicazioni/||;s|"$||'
}

gruppo() {   # $1 titolo del gruppo, $2 classe della griglia, $3 contenuto
    [ -z "$3" ] && return
    printf '  <h3>%s</h3>\n  <div class="cards %s">\n%s\n  </div>\n\n' "$1" "$2" "$3"
}

# --- controllo: assegnazioni che non corrispondono a niente ---
while IFS='~' read -r area tipo a b; do
    case "$area" in ''|'#'*) continue ;; esac
    case " $AREE " in *" $area "*) ;; *) echo "ATTENZIONE: area sconosciuta '$area' in $ASSEGNAZIONI"; continue ;; esac
    case "$tipo" in
        evento)
            trovato=no
            while IFS='~' read -r _ t d _; do
                [ "$(trim "$t")~$(trim "$d")" = "$a~$b" ] && trovato=si && break
            done < eventi/lista_eventi.txt
            [ $trovato = no ] && echo "ATTENZIONE: evento non trovato in eventi/lista_eventi.txt: $a ~ $b" ;;
        pubblicazione)
            lista_pub | grep -Fxq "$a" || echo "ATTENZIONE: $a non e' in pubblicazioni.html" ;;
        *) echo "ATTENZIONE: tipo sconosciuto '$tipo' (usa evento o pubblicazione)" ;;
    esac
done < "$ASSEGNAZIONI"

for area in $AREE; do
    out="aree/$area.html"
    notizie=""; eventi=""; pubs=""

    while IFS='~' read -r img titolo link tag; do
        [ -z "$img" ] && continue
        [ "$(area_di_tag "$(trim "$tag")")" = "$area" ] || continue
        notizie="$notizie$(card "Notizia" "$(risolvi risultati_progetti "$img")" "$(trim "$titolo")" "$(risolvi risultati_progetti "$link")" "$(trim "$tag")" tag)
"
    done < risultati_progetti/lista_eventi.txt

    while IFS='~' read -r img titolo data link; do
        [ -z "$img" ] && continue
        assegnato "$area~evento~$(trim "$titolo")~$(trim "$data")" || continue
        eventi="$eventi$(card "Evento" "$(risolvi eventi "$img")" "$(trim "$titolo")" "$(risolvi eventi "$link")" "$(trim "$data")" "")
"
    done < eventi/lista_eventi.txt

    for f in $(lista_pub); do
        assegnato "$area~pubblicazione~$f" || continue
        pubs="$pubs$(card_pub "pubblicazioni/$f")
"
    done

    {
        cat <<HEAD
<!doctype html>
<!-- Generato da create_aree.sh: non modificare a mano.
     Per cambiare i contenuti si modificano le liste del sito e
     aree/assegnazioni.txt, per cambiare l'aspetto aree/aree.css. -->
<html lang="it">
<head>
  <meta charset="UTF-8">
  <title>$area</title>
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <link href="https://fonts.googleapis.com/css?family=Open+Sans:400,600,300" rel="stylesheet" type="text/css">
  <link rel="stylesheet" href="aree.css">
</head>
<body>

HEAD
        gruppo "Notizie" "" "$notizie"
        gruppo "Eventi" "" "$eventi"
        gruppo "Pubblicazioni" "pubs" "$pubs"
        if [ -z "$notizie$eventi$pubs" ]; then
            echo '  <p class="vuoto">Presto qui notizie, eventi e pubblicazioni di quest'"'"'area.</p>'
        fi
        printf '</body>\n</html>\n'
    } > "$out"

    printf '%-20s notizie %2d  eventi %2d  pubblicazioni %2d\n' "$area" \
        "$(printf '%s' "$notizie" | grep -c 'class="card"')" \
        "$(printf '%s' "$eventi" | grep -c 'class="card"')" \
        "$(printf '%s' "$pubs" | grep -c 'class="card pub"')"
done
