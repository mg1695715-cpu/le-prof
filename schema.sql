-- LE PROF : à coller dans Supabase > SQL Editor > Run
create table profiles(id uuid primary key references auth.users on delete cascade,
  nom text, niveau text check (niveau in ('3','T')), serie text,
  role text not null default 'eleve' check (role in ('eleve','admin')), created_at timestamptz default now());
create table courses(id bigint generated always as identity primary key, niveau text, serie text, matiere text,
  chapitre text, titre text, contenu jsonb, publie boolean default false, created_at timestamptz default now());
create table exam_papers(id bigint generated always as identity primary key, examen text check (examen in ('BEPC','BAC')),
  annee int check (annee between 2010 and 2026), matiere text, serie text, session text default 'normale',
  pdf_url text, corrige jsonb, verifie boolean default false);
create table exercises(id bigint generated always as identity primary key, niveau text, matiere text,
  difficulte text, question text, options jsonb, bonne_reponse int, explication text, publie boolean default true);
create table progress(user_id uuid references profiles(id) on delete cascade, course_id bigint references courses(id) on delete cascade,
  done_at timestamptz default now(), primary key(user_id,course_id));
create table results(id bigint generated always as identity primary key, user_id uuid references profiles(id) on delete cascade,
  type text, matiere text, score numeric, total numeric, created_at timestamptz default now());

create function is_admin() returns boolean language sql security definer stable as
$$ select exists(select 1 from profiles where id=auth.uid() and role='admin') $$;

create function new_user() returns trigger language plpgsql security definer as
$$ begin insert into profiles(id,nom) values(new.id,new.raw_user_meta_data->>'nom'); return new; end $$;
create trigger on_signup after insert on auth.users for each row execute function new_user();

alter table profiles enable row level security; alter table courses enable row level security;
alter table exam_papers enable row level security; alter table exercises enable row level security;
alter table progress enable row level security; alter table results enable row level security;

create policy p_sel on profiles for select using (id=auth.uid() or is_admin());
create policy p_upd on profiles for update using (id=auth.uid()) with check (id=auth.uid() and role='eleve');
create policy p_adm on profiles for all using (is_admin());
create policy c_read on courses for select using (publie or is_admin());
create policy c_adm on courses for all using (is_admin());
create policy e_read on exam_papers for select using (verifie or is_admin());
create policy e_adm on exam_papers for all using (is_admin());
create policy x_read on exercises for select using (publie or is_admin());
create policy x_adm on exercises for all using (is_admin());
create policy g_own on progress for all using (user_id=auth.uid()) with check (user_id=auth.uid());
create policy r_own on results for all using (user_id=auth.uid()) with check (user_id=auth.uid());
-- Premier admin : UPDATE profiles SET role='admin' WHERE id='<ton id>';  (à faire ici, jamais depuis l'appli)
