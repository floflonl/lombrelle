# L'ombrelle webshop

Statische website (HTML) met Supabase als backend: producten, bestellingen, berichten en het adminpaneel.

## 1. Online zetten
Sleep de map naar Netlify, Vercel of Cloudflare Pages (geen build nodig), of zet hem op GitHub Pages.

## 2. Beheerder aanmaken (eenmalig)
1. Supabase → project **lombrelle** → Authentication → Users → *Add user* (e-mail + wachtwoord, vink "Auto confirm" aan).
2. Supabase → SQL Editor, voer uit (vul je eigen e-mailadres in):
   `insert into public.admins (user_id) select id from auth.users where email = 'jouw@email.nl';`
3. Authentication → Sign In / Providers → zet "Allow new users to sign up" **uit**.
4. Open de site, klik onderaan op **Beheer** en log in.

## 3. Naar GitHub
```
git init
git add .
git commit -m "L'ombrelle webshop"
git branch -M main
git remote add origin https://github.com/JOUW-NAAM/lombrelle.git
git push -u origin main
```

`config.js` bevat alleen de publieke projectsleutel. Geheime sleutels (service_role) horen hier nooit in.
`supabase/schema.sql` is de database die al op het project staat.

## Huisstijl
`brand/` bevat de logo's als SVG (hoofdlogo, horizontaal, sticker, app-icoon), rechtstreeks uit het Figma-bestand.
De site gebruikt dezelfde paden inline, dus de logo's blijven scherp en passen zich aan de lichte en donkere modus aan.
