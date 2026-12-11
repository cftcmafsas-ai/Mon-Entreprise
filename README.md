# Mon Entreprise

Mon Entreprise est l'espace professionnel de l'écosystème Mon Univers.

## Rubriques

- Identité et coordonnées de l'entreprise
- Dossiers des collaborateurs
- Équipes, fonctions et responsabilités
- Courriers et documents administratifs
- Demandes et suivi
- Congés et absences
- Salaires et bulletins
- Historique des communications

## Architecture et sécurité

- Authentification et autorisations centralisées par Mon Univers.
- Projet Supabase central : `lsvfgknxxbhpsgptfxwt`.
- Données métier enregistrées dans `public.app_records`, cloisonnées par propriétaire et par `app_slug = mon-entreprise`.
- Aucune base Supabase, aucun compte ni aucun stockage autonome.
- Les dossiers de rémunération restent réservés aux utilisateurs disposant d'un accès autorisé.
- L'accès individuel des collaborateurs et l'envoi direct de messages nécessitent une évolution complémentaire du modèle central de membres et de permissions. L'interface ne prétend pas que ces flux sont déjà activés.

## Développement

Application HTML/CSS/JavaScript sans serveur autonome. Le transfert de session depuis Mon Univers utilise le mécanisme central `create-app-session` et un jeton temporaire Supabase.

Le dépôt est destiné à être publié avec Cloudflare Pages via GitHub. Aucun déploiement Vercel ou Netlify.
