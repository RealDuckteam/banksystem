const form = document.querySelector('form');
const felder = form.querySelector('fieldset');
const betrag = document.querySelector('#betrag');
const meldung = document.querySelector('output');
const euro = new Intl.NumberFormat('de-DE', {
  style: 'currency',
  currency: 'EUR',
  maximumFractionDigits: 0,
  minimumFractionDigits: 0
});

let sitzung = 0;

async function senden(weg, daten = {}) {
  const antwort = await fetch(`https://${GetParentResourceName()}/${weg}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(daten)
  });
  if (!antwort.ok) throw new Error(String(antwort.status));
  return antwort.json();
}

function kontostand(konto) {
  document.querySelector('#bank').textContent = euro.format(konto.bank);
  document.querySelector('#bar').textContent = euro.format(konto.bar);
}

const menue = document.querySelectorAll('nav button');
const titel = document.querySelector('#titel');
const bestaetigen = form.querySelector('[type="submit"]');
let seite;

function wechseln(taste) {
  seite = taste.value;
  for (const eintrag of menue) {
    if (eintrag === taste) eintrag.setAttribute('aria-current', 'page');
    else eintrag.removeAttribute('aria-current');
  }

  titel.textContent = taste.textContent.trim();
  form.reset();
  form.hidden = seite === 'konto';
  titel.parentElement.classList.toggle('uebersicht', form.hidden);
  meldung.textContent = '';
  if (form.hidden) {
    taste.focus();
  } else {
    bestaetigen.textContent = seite === 'einzahlen' ? 'Einzahlung bestätigen' : 'Abhebung bestätigen';
    betrag.focus();
  }
}

for (const taste of menue) {
  taste.addEventListener('click', () => wechseln(taste));
}

function buchungSperren(gesperrt) {
  felder.disabled = gesperrt;
  for (const taste of menue) taste.disabled = gesperrt;
}

window.addEventListener('message', ({ data }) => {
  if (data.typ !== 'auf' && data.typ !== 'zu') return;
  sitzung++;
  document.body.hidden = data.typ === 'zu';
  if (document.body.hidden) return;

  kontostand(data.konto);
  document.querySelector('#ablauf').textContent = data.konto.gueltigBis || '–';
  document.querySelector('#inhaber').textContent = data.konto.inhaber || '–';
  document.querySelector('#kartennummer').textContent = `•••• •••• •••• ${data.konto.kartenende || '••••'}`;
  buchungSperren(false);
  wechseln(menue[0]);
});

for (const taste of document.querySelectorAll('.betraege button')) {
  taste.addEventListener('click', () => {
    betrag.value = taste.value;
    betrag.focus();
  });
}

form.addEventListener('submit', async event => {
  event.preventDefault();
  if (felder.disabled || form.hidden) return;

  const aktion = seite;
  const summe = betrag.valueAsNumber;
  const beimAbsenden = sitzung;
  buchungSperren(true);
  try {
    const konto = await senden('buchen', { aktion, betrag: summe });
    if (beimAbsenden !== sitzung) return;
    if (konto.fehler) {
      meldung.textContent = konto.fehler;
      return;
    }

    kontostand(konto);
    buchungSperren(false);
    wechseln(menue[0]);
    const vorgang = aktion === 'einzahlen' ? 'eingezahlt' : 'abgehoben';
    meldung.textContent = `${euro.format(summe)} ${vorgang}.`;
  } catch {
    if (beimAbsenden === sitzung) meldung.textContent = 'Keine Antwort. Öffne dein Konto erneut und prüfe den Stand.';
  } finally {
    if (beimAbsenden === sitzung) buchungSperren(false);
  }
});

async function schliessen() {
  try {
    await senden('zu');
  } catch {
    meldung.textContent = 'Schließen fehlgeschlagen. Versuch es noch einmal.';
  }
}

document.querySelector('#zu').addEventListener('click', schliessen);
window.addEventListener('keydown', event => {
  if (event.key === 'Escape' && !document.body.hidden) schliessen();
});
