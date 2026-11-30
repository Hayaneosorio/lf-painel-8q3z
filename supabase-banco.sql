-- =====================================================================
-- Placa FIPE · CRM — estrutura do banco no Supabase
-- Cole tudo no Supabase em: SQL Editor > New query > Run
-- Pode rodar de novo sem problema (não apaga dados).
-- =====================================================================

create table if not exists public.leads (
  id          uuid primary key default gen_random_uuid(),
  tipo        text not null check (tipo in ('venda','compra')),  -- venda = quer vender · compra = procurando carro
  status      text,
  nome        text not null,
  tel         text,
  -- carro do cliente que quer vender
  placa       text,
  marca       text,
  modelo      text,
  versao      text,
  ano_fab     integer,
  ano_mod     integer,
  comb        text,
  cor         text,
  km          integer,
  fipe_valor  integer,   -- em reais
  fipe_cod    text,
  fipe_mes    text,
  oferta      integer,   -- sua oferta, em reais
  pedido      integer,   -- quanto o cliente pede, em reais
  -- o que o cliente procura
  ano_min     integer,
  ano_max     integer,
  preco_max   integer,
  obs         text,
  descartados text[] not null default '{}',  -- carros que o cliente que procura não quis
  criado_por  text,
  criado      timestamptz not null default now(),
  atualizado  timestamptz not null default now()
);

create index if not exists leads_tipo_idx  on public.leads (tipo);
create index if not exists leads_placa_idx on public.leads (placa);

grant select, insert, update, delete on public.leads to authenticated;
revoke all on public.leads from anon;

-- Segurança: só quem tem login na loja lê e grava.
-- Sem login (mesmo com o link do app e a chave pública) não se vê nada.
alter table public.leads enable row level security;

drop policy if exists "equipe le"     on public.leads;
drop policy if exists "equipe cria"   on public.leads;
drop policy if exists "equipe edita"  on public.leads;
drop policy if exists "equipe apaga"  on public.leads;
create policy "equipe le"    on public.leads for select to authenticated using (true);
create policy "equipe cria"  on public.leads for insert to authenticated with check (true);
create policy "equipe edita" on public.leads for update to authenticated using (true) with check (true);
create policy "equipe apaga" on public.leads for delete to authenticated using (true);

-- Atualização ao vivo: o que um vendedor cadastra aparece na hora no celular do outro.
do $$ begin
  alter publication supabase_realtime add table public.leads;
exception when duplicate_object then null; end $$;

-- Atualização (30/11/2026): coluna para o botão "Sem interesse" dos cruzamentos.
alter table public.leads add column if not exists descartados text[] not null default '{}';

-- Atualização (30/11/2026): registro de venda (botão "Vendeu" e tela Resultados).
alter table public.leads
  add column if not exists vendido_para text,      -- id do cliente que comprou
  add column if not exists valor_venda  integer,   -- por quanto a loja vendeu, em reais
  add column if not exists valor_compra integer,   -- quanto a loja pagou ao dono, em reais
  add column if not exists data_venda   date;

-- Atualização (30/11/2026): estoque, aniversariantes e Instagram.
alter table public.leads alter column nome drop not null;   -- carro de estoque pode não ter dono cadastrado
alter table public.leads
  add column if not exists data_nasc   date,     -- ano 1900 = ano não informado
  add column if not exists instagram   text,
  add column if not exists preco_venda integer,  -- preço anunciado do carro no estoque
  add column if not exists parabens_em date;     -- último dia em que o cliente foi parabenizado

-- Atualização (30/11/2026): anúncios de fora (OLX, Webmotors…) anotados no cliente que procura carro.
alter table public.leads add column if not exists anuncios jsonb not null default '[]'::jsonb;
