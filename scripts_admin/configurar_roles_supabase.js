
const admin = require('firebase-admin');
const path = require('path');

const serviceAccount = require(
  path.join(__dirname, 'serviceAccountKey.json')
);

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const auth = admin.auth();

async function configurarRoles() {
  let pagina;
  let revisados = 0;
  let actualizados = 0;
  let errores = 0;

  do {
    const resultado = await auth.listUsers(1000, pagina);

    for (const usuario of resultado.users) {
      revisados++;

      try {
        // Conservamos todos los custom claims anteriores.
        const claimsActuales = usuario.customClaims || {};

        if (claimsActuales.role === 'authenticated') {
          console.log(
            `YA CONFIGURADO: ${usuario.email || usuario.uid}`
          );
          continue;
        }

        // Agregamos el rol requerido por Supabase.
        await auth.setCustomUserClaims(usuario.uid, {
          ...claimsActuales,
          role: 'authenticated',
        });

        actualizados++;

        console.log(
          `ACTUALIZADO: ${usuario.email || usuario.uid}`
        );
      } catch (error) {
        errores++;

        console.error(
          `ERROR: ${usuario.email || usuario.uid}`,
          error.message
        );
      }
    }

    pagina = resultado.pageToken;
  } while (pagina);

  console.log('\n========== RESULTADO ==========');
  console.log(`Usuarios revisados: ${revisados}`);
  console.log(`Usuarios actualizados: ${actualizados}`);
  console.log(`Errores: ${errores}`);
  console.log('================================');

  if (errores > 0) {
    process.exitCode = 1;
  }
}

configurarRoles().catch((error) => {
  console.error('Error general:', error);
  process.exitCode = 1;
});
