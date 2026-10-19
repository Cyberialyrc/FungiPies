
const admin = require('firebase-admin');

const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

async function verificarClaims() {
  let pagina;
  let total = 0;
  let conClaims = 0;

  do {
    const resultado = await admin.auth().listUsers(1000, pagina);

    for (const usuario of resultado.users) {
      total++;

      const claims = usuario.customClaims || {};

      if (Object.keys(claims).length > 0) {
        conClaims++;
        console.log(
          `Usuario ${total}:`,
          JSON.stringify(claims)
        );
      }
    }

    pagina = resultado.pageToken;
  } while (pagina);

  console.log('\n=== RESULTADO ===');
  console.log('Usuarios revisados:', total);
  console.log('Usuarios con custom claims:', conClaims);
  console.log('=================');
}

verificarClaims().catch((error) => {
  console.error('Error:', error.message);
  process.exitCode = 1;
});
