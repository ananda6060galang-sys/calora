import React, { useMemo } from 'react';
import { useAdmin } from '../../context/AdminContext';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';
import { useCountUp } from '../../hooks/useCountUp';
import { Link } from 'react-router-dom';

export const DashboardStatCards: React.FC = () => {
  const { foods, categories, users } = useAdmin();
  const { language } = useThemeLanguage();

  const totalFoods = foods.length;
  const totalCategories = categories.length;
  const totalUsers = users.length;

  const avgCalories = useMemo(() => {
    if (foods.length === 0) return 0;
    const sum = foods.reduce((acc, f) => acc + (Number(f.calories) || 0), 0);
    return Math.round(sum / foods.length);
  }, [foods]);

  const highProteinCount = useMemo(
    () => foods.filter((f) => (Number(f.protein_g) || 0) >= 20).length,
    [foods]
  );

  const animatedFoods = useCountUp(totalFoods, 650);
  const animatedAvgCalories = useCountUp(avgCalories, 700);
  const animatedCategories = useCountUp(totalCategories, 550);
  const animatedUsers = useCountUp(totalUsers, 650);

  const foodBars = [34, 42, 22, 46];
  const energyBars = [40, 26, 48, 36];
  const userBars = [30, 44, 24, 38];

  return (
    <section className="grid grid-cols-1 lg:grid-cols-3 gap-6 mb-6 select-none">
      {/* ── CARD 1: TOTAL CATALOG FOODS (Dark Obsidian Hero) ──── */}
      <Link
        to="/foods"
        className="rounded-[22px] p-6 bg-[#0B1B10] text-white border border-white/[0.06] hover:border-[#22C55E]/40 hover-card-lift flex items-end justify-between min-h-[132px] group focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]"
      >
        <div className="space-y-1.5">
          <span className="text-xs font-medium text-[#A3B8A8] block">
            {language === 'id' ? 'Total Katalog Makanan' : 'Total Catalog Foods'}
          </span>
          <div className="text-[30px] font-bold tracking-tight tabular-nums leading-none text-white">
            {animatedFoods} {language === 'id' ? 'menu' : 'items'}
          </div>
          <span className="text-xs font-medium text-[#22C55E] block pt-0.5">
            {language === 'id'
              ? `Di ${totalCategories} kategori makanan`
              : `Across ${totalCategories} food categories`}
          </span>
        </div>

        <div className="flex items-end space-x-1.5 h-12 shrink-0 pb-0.5">
          {foodBars.map((h, i) => (
            <span
              key={i}
              style={{ height: `${h}px` }}
              className={`w-2 rounded-full origin-bottom transition-transform duration-200 group-hover:scale-y-105 ${
                i === 1 || i === 3 ? 'bg-[#22C55E]' : 'bg-[#165C2E]'
              }`}
            />
          ))}
        </div>
      </Link>

      {/* ── CARD 2: AVERAGE FOOD ENERGY (Light Paper Card) ────── */}
      <Link
        to="/analytics"
        className="rounded-[22px] p-6 bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] hover:border-[#16A34A]/40 hover-card-lift flex items-end justify-between min-h-[132px] group focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]"
      >
        <div className="space-y-1.5">
          <span className="text-xs font-medium text-[#526056] dark:text-stone-400 block">
            {language === 'id' ? 'Rata-rata Energi Makanan' : 'Average Food Energy'}
          </span>
          <div className="flex items-baseline space-x-1.5 leading-none">
            <span className="text-[30px] font-bold tracking-tight tabular-nums text-[#111813] dark:text-white">
              {animatedAvgCalories}
            </span>
            <span className="text-sm font-medium text-[#526056] dark:text-stone-400">
              / 250 kcal
            </span>
          </div>
          <span className="text-xs font-medium text-[#15803D] dark:text-[#4ADE80] block pt-0.5">
            {language === 'id'
              ? `${highProteinCount} menu tinggi protein (>=20g)`
              : `${highProteinCount} high-protein dishes (>=20g)`}
          </span>
        </div>

        <div className="flex items-end space-x-1.5 h-12 shrink-0 pb-0.5">
          {energyBars.map((h, i) => (
            <span
              key={i}
              style={{ height: `${h}px` }}
              className={`w-2 rounded-full origin-bottom transition-transform duration-200 group-hover:scale-y-105 ${
                i === 0 || i === 3
                  ? 'bg-[#DC2626] dark:bg-[#FF6B57]'
                  : i === 2
                  ? 'bg-[#0B1B10] dark:bg-white'
                  : 'bg-[#E5EAE6] dark:bg-[#2A342B]'
              }`}
            />
          ))}
        </div>
      </Link>

      {/* ── CARD 3: CATEGORIES & ACTIVE USERS (Light Paper Card) ─ */}
      <Link
        to="/categories"
        className="rounded-[22px] p-6 bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] hover:border-[#16A34A]/40 hover-card-lift flex items-end justify-between min-h-[132px] group focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]"
      >
        <div className="space-y-1.5">
          <span className="text-xs font-medium text-[#526056] dark:text-stone-400 block">
            {language === 'id' ? 'Kategori & Pengguna Aktif' : 'Categories & Active Users'}
          </span>
          <div className="flex items-baseline space-x-2 leading-none">
            <span className="text-[30px] font-bold tracking-tight tabular-nums text-[#111813] dark:text-white">
              {animatedCategories} {language === 'id' ? 'grup' : 'groups'}
            </span>
            <span className="text-xs font-medium text-[#526056] dark:text-stone-400 tabular-nums">
              · {animatedUsers} {language === 'id' ? 'pengguna' : 'users'}
            </span>
          </div>
          <span className="text-xs font-medium text-[#15803D] dark:text-[#4ADE80] block pt-0.5">
            {language === 'id'
              ? 'Kuota gratis: 3 scan/hari · 1/minggu'
              : 'Free quota: 3 scans/day · 1/week'}
          </span>
        </div>

        <div className="flex items-end space-x-1.5 h-12 shrink-0 pb-0.5">
          {userBars.map((h, i) => (
            <span
              key={i}
              style={{ height: `${h}px` }}
              className={`w-2 rounded-full origin-bottom transition-transform duration-200 group-hover:scale-y-105 ${
                i === 0 || i === 2 ? 'bg-[#22C55E]' : 'bg-[#86EFAC] dark:bg-[#1E4728]'
              }`}
            />
          ))}
        </div>
      </Link>
    </section>
  );
};
