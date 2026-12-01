import React, { useMemo, useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { useAdmin } from '../context/AdminContext';
import { useThemeLanguage } from '../context/ThemeLanguageContext';
import { useCountUp } from '../hooks/useCountUp';
import { AdminHeader } from '../components/layout/AdminHeader';
import {
  Download,
  Flame,
  Zap,
  CheckCircle2,
  Camera,
  Sparkles,
} from 'lucide-react';

export const Analytics: React.FC = () => {
  const { foods, categories } = useAdmin();
  const { t, language } = useThemeLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [chartsMounted, setChartsMounted] = useState(false);
  const [hoveredBarIdx, setHoveredBarIdx] = useState<number | null>(null);
  const [hoveredSlice, setHoveredSlice] = useState<'top2' | 'mid2' | 'rest' | null>(null);

  useEffect(() => {
    const id = requestAnimationFrame(() => setChartsMounted(true));
    return () => cancelAnimationFrame(id);
  }, []);

  const avgCalories = useMemo(() => {
    if (foods.length === 0) return 0;
    return Math.round(foods.reduce((acc, f) => acc + (f.calories || 0), 0) / foods.length);
  }, [foods]);

  const highProteinCount = useMemo(() => {
    return foods.filter((f) => f.protein_g >= 20).length;
  }, [foods]);

  const categorizedCount = useMemo(() => {
    return foods.filter((f) => Boolean(f.category || f.category_id)).length;
  }, [foods]);

  const catalogCompletenessPct = useMemo(() => {
    if (foods.length === 0) return 100;
    return Math.round((categorizedCount / foods.length) * 100);
  }, [categorizedCount, foods.length]);

  const animatedAvgKcal = useCountUp(avgCalories, 700);
  const animatedHighProtein = useCountUp(highProteinCount, 600);
  const animatedFoodsTotal = useCountUp(foods.length, 700);
  const animatedQualityPct = useCountUp(catalogCompletenessPct, 750);

  const categoryCounts = useMemo(() => {
    const q = searchTerm.toLowerCase().trim();
    const list = categories
      .filter((c) => !q || c.name.toLowerCase().includes(q))
      .map((c) => ({
        name: c.name,
        count: foods.filter((f) => f.category === c.name || f.category_id === c.id).length,
      }))
      .sort((a, b) => b.count - a.count);
    return list.slice(0, 8);
  }, [categories, foods, searchTerm]);

  const peakCount = useMemo(
    () => Math.max(...categoryCounts.map((c) => c.count), 1),
    [categoryCounts]
  );

  // Compute real 3-group focus split for the Donut Chart
  const donutSplit = useMemo(() => {
    const total = Math.max(foods.length, 1);
    const top2 = categoryCounts.slice(0, 2).reduce((acc, c) => acc + c.count, 0);
    const mid2 = categoryCounts.slice(2, 4).reduce((acc, c) => acc + c.count, 0);
    const rest = Math.max(0, foods.length - top2 - mid2);
    const p1 = Math.round((top2 / total) * 100);
    const p2 = Math.round((mid2 / total) * 100);
    const p3 = Math.max(0, 100 - p1 - p2);
    return { top2, mid2, rest, p1, p2, p3 };
  }, [foods.length, categoryCounts]);

  const handleExportCsv = () => {
    const headers = ['Food Name', 'Category', 'Calories (kcal)', 'Protein (g)', 'Carbs (g)', 'Fat (g)'];
    const rows = foods.map((f) => [
      `"${(f.name || '').replace(/"/g, '""')}"`,
      `"${(f.category || 'General').replace(/"/g, '""')}"`,
      String(f.calories || 0),
      String(f.protein_g || 0),
      String(f.carbs_g || 0),
      String(f.fat_g || 0),
    ]);
    const csv = [headers.join(','), ...rows.map((r) => r.join(','))].join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `calora-analytics-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
  };

  const ringRadius = 66;
  const cCircumference = 2 * Math.PI * ringRadius;
  const arcGap = 8;
  const rawDash1 = (donutSplit.p1 / 100) * cCircumference;
  const rawDash2 = (donutSplit.p2 / 100) * cCircumference;
  const rawDash3 = (donutSplit.p3 / 100) * cCircumference;
  const seg1 = Math.max(0, rawDash1 - arcGap);
  const seg2 = Math.max(0, rawDash2 - arcGap);
  const seg3 = Math.max(0, rawDash3 - arcGap);

  const highProteinPct = foods.length > 0 ? Math.round((highProteinCount / foods.length) * 100) : 0;

  const activeCenterMetric = useMemo(() => {
    if (hoveredSlice === 'top2') {
      return {
        value: `${donutSplit.p1}%`,
        sub: language === 'id' ? `Top 2 · ${donutSplit.top2} item` : `Top 2 · ${donutSplit.top2} items`,
      };
    }
    if (hoveredSlice === 'mid2') {
      return {
        value: `${donutSplit.p2}%`,
        sub: language === 'id' ? `Mid 2 · ${donutSplit.mid2} item` : `Mid 2 · ${donutSplit.mid2} items`,
      };
    }
    if (hoveredSlice === 'rest') {
      return {
        value: `${donutSplit.p3}%`,
        sub: language === 'id' ? `Lainnya · ${donutSplit.rest} item` : `Other · ${donutSplit.rest} items`,
      };
    }
    return {
      value: String(animatedFoodsTotal),
      sub: language === 'id' ? 'Total Item' : 'Catalog Items',
    };
  }, [hoveredSlice, donutSplit, animatedFoodsTotal, language]);

  return (
    <div className="space-y-6 font-sans pb-12">
      {/* ── HEADER WITH SEARCH + EXPORT CSV ─────────────────────────── */}
      <AdminHeader
        title={t('analytics')}
        subtitle={t('analyticsSubtitle')}
        actionLabel="Export CSV"
        actionIcon={Download}
        onAction={handleExportCsv}
        showSearch={true}
        searchValue={searchTerm}
        onSearchChange={setSearchTerm}
        searchPlaceholder={
          language === 'id'
            ? 'Filter kategori atau metrik nutrisi...'
            : 'Search catalog or nutrition metrics...'
        }
      />

      {/* ── 4-CARD CALORA PAGE 1 KPI STRIP ─────────────────────────── */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-5">
        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Rata-rata Kalori' : 'Avg Calorie Density'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {animatedAvgKcal}{' '}
              <span className="text-sm font-medium text-[#6F7E72] dark:text-[#98A89A]">kcal</span>
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#F4F7F4] dark:bg-[#202820] text-[#3F4E43] dark:text-[#D4E2D5] flex items-center justify-center shrink-0">
            <Flame className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Menu Tinggi Protein' : 'High-Protein Items'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {animatedHighProtein}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#EBF7EA] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] flex items-center justify-center shrink-0">
            <Zap className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Cakupan Terverifikasi' : 'Verified Foods'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {animatedFoodsTotal}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#F4F7F4] dark:bg-[#202820] text-[#3F4E43] dark:text-[#D4E2D5] flex items-center justify-center shrink-0">
            <CheckCircle2 className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Kelengkapan Katalog' : 'Catalog Completeness'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {animatedQualityPct}%
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#0B1B10] text-[#4ADE80] dark:bg-[#B8FF3B] dark:text-[#0C2417] flex items-center justify-center shrink-0">
            <Sparkles className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>
      </div>

      {/* ── MID ROW: 3-CARD PRECISION FIGMA BENTO (Gauge + Bars + Donut) ── */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-stretch">
        {/* Clean Semicircle Catalog Health Gauge (no overlapping arc bug, solid #16A34A) */}
        <div className="lg:col-span-3 rounded-[22px] p-6 bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] hover-card-lift flex flex-col justify-between">
          <div className="flex items-start justify-between gap-2">
            <div>
              <h3 className="text-base font-bold tracking-tight text-[#111813] dark:text-white">
                {language === 'id' ? 'Kualitas Katalog' : 'Catalog Health'}
              </h3>
              <p className="text-xs text-[#6D7E71] dark:text-stone-400 mt-0.5">
                {language === 'id' ? 'Kelengkapan nutrisi & kategori' : 'Nutrition & category coverage'}
              </p>
            </div>
            <span className="inline-flex items-center px-2 py-0.5 rounded-full bg-[#DCFCE7] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] text-[10px] font-bold">
              {catalogCompletenessPct === 100 ? 'Verified' : 'Syncing'}
            </span>
          </div>

          <div className="flex flex-col items-center my-3">
            <div className="relative w-full max-w-[210px] flex flex-col items-center">
              <svg viewBox="0 0 220 124" className="w-full h-auto overflow-visible" fill="none">
                <path
                  d="M 26 108 A 84 84 0 0 1 194 108"
                  className="stroke-[#E9F0EA] dark:stroke-[#233227]"
                  strokeWidth="12"
                  strokeLinecap="round"
                  fill="none"
                />
                <path
                  pathLength={100}
                  d="M 26 108 A 84 84 0 0 1 194 108"
                  stroke="#16A34A"
                  strokeWidth="12"
                  strokeLinecap="round"
                  strokeDasharray="100"
                  strokeDashoffset={chartsMounted ? Math.max(0, 100 - catalogCompletenessPct) : 100}
                  className="transition-[stroke-dashoffset] duration-700 ease-[cubic-bezier(0.22,1,0.36,1)]"
                  fill="none"
                />
              </svg>
              <div className="-mt-14 text-center">
                <span className="text-[32px] font-bold tracking-tight text-[#111813] dark:text-white tabular-nums leading-none block">
                  {animatedQualityPct}%
                </span>
                <span className="text-xs font-medium text-[#6D7E71] dark:text-stone-400 mt-1.5 block tabular-nums">
                  {categorizedCount} / {foods.length} {language === 'id' ? 'terkategori' : 'categorized'}
                </span>
              </div>
            </div>
          </div>

          <Link
            to="/foods"
            className="w-full py-2.5 px-4 rounded-xl bg-[#F4F7F4] hover:bg-[#E8F1E9] dark:bg-[#202820] dark:hover:bg-[#263327] text-xs font-semibold text-[#111813] dark:text-white transition-colors flex items-center justify-center"
          >
            <span>{language === 'id' ? 'Lihat Katalog Makanan' : 'Browse Foods Catalog'}</span>
          </Link>
        </div>

        {/* Category Volume Vertical Bar Chart */}
        <div className="lg:col-span-6 rounded-[22px] p-6 bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] hover-card-lift flex flex-col justify-between">
          <div className="flex items-start justify-between gap-3">
            <div>
              <h3 className="text-base font-bold tracking-tight text-[#111813] dark:text-white">
                {language === 'id' ? 'Volume Kategori' : 'Category Volume'}
              </h3>
              <p className="text-xs text-[#6D7E71] dark:text-stone-400 mt-0.5">
                {foods.length} {language === 'id' ? 'makanan terverifikasi di' : 'verified foods across'} {categories.length} {language === 'id' ? 'kategori' : 'categories'}
              </p>
            </div>
            <span className="px-3 py-1 rounded-full bg-[#0B1B10] dark:bg-[#B8FF3B] text-white dark:text-[#0C2417] text-[11px] font-bold tabular-nums shrink-0">
              Peak: {peakCount}
            </span>
          </div>

          <div className="relative flex items-end justify-between gap-2.5 sm:gap-3 h-48 pt-7 border-b border-[#E5EBE6] dark:border-[#2A342B] pb-3 mt-4">
            <div className="absolute inset-0 top-7 pb-3 flex flex-col justify-between pointer-events-none" aria-hidden="true">
              <div className="border-b border-dashed border-[#EEF3EE] dark:border-white/[0.04]" />
              <div className="border-b border-dashed border-[#EEF3EE] dark:border-white/[0.04]" />
              <div />
            </div>

            {categoryCounts.map((item, idx) => {
              const heightPct = Math.max(16, Math.round((item.count / peakCount) * 100));
              const isPeak = idx === 0;
              const isHovered = hoveredBarIdx === idx;
              const isDimmed = hoveredBarIdx !== null && !isHovered;

              return (
                <div
                  key={item.name}
                  onMouseEnter={() => setHoveredBarIdx(idx)}
                  onMouseLeave={() => setHoveredBarIdx(null)}
                  className="flex-1 flex flex-col items-center h-full justify-end group cursor-pointer relative z-10"
                >
                  <span
                    className={`text-[11px] font-bold tabular-nums mb-1.5 transition-colors duration-150 ${
                      isHovered
                        ? 'text-[#0B1B10] dark:text-[#B8FF3B]'
                        : 'text-[#6D7E71] dark:text-stone-400'
                    }`}
                  >
                    {item.count}
                  </span>
                  <div
                    style={{ height: `${heightPct}%` }}
                    className={`w-full max-w-[34px] rounded-t-xl rounded-b-md origin-bottom transition-[opacity,background-color] duration-200 ${
                      isPeak
                        ? 'bg-[#0B1B10] dark:bg-[#B8FF3B]'
                        : idx === 1
                        ? 'bg-[#22C55E]'
                        : idx === 2
                        ? 'bg-[#4ADE80]'
                        : 'bg-[#A7EFC1] dark:bg-[#24472D]'
                    } ${isDimmed ? 'opacity-45' : 'opacity-100'}`}
                  />
                </div>
              );
            })}
          </div>
          <div className="flex items-center justify-between gap-2 pt-2.5 text-[11px] font-semibold text-[#6D7E71] dark:text-stone-400">
            {categoryCounts.map((item, idx) => (
              <span
                key={item.name}
                className={`flex-1 text-center truncate transition-colors ${
                  hoveredBarIdx === idx || (hoveredBarIdx === null && idx === 0)
                    ? 'text-[#111813] dark:text-white font-bold'
                    : ''
                }`}
              >
                {item.name}
              </span>
            ))}
          </div>
        </div>

        {/* Interactive Precision Segmented Donut Ring */}
        <div className="lg:col-span-3 rounded-[22px] p-6 bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] hover-card-lift flex flex-col justify-between">
          <div>
            <h3 className="text-base font-bold tracking-tight text-[#111813] dark:text-white">
              {language === 'id' ? 'Distribusi Fokus' : 'Catalog Focus'}
            </h3>
            <p className="text-xs text-[#6D7E71] dark:text-stone-400 mt-0.5">
              {language === 'id' ? `Proporsi ${foods.length} menu aktif` : `Share across ${foods.length} curated items`}
            </p>
          </div>

          <div className="relative w-40 h-40 mx-auto my-3 flex items-center justify-center">
            <svg viewBox="0 0 176 176" className="w-full h-full" fill="none">
              <circle
                cx="88"
                cy="88"
                r={ringRadius}
                className="stroke-[#E9F0EA] dark:stroke-[#233227]"
                strokeWidth="13"
                fill="none"
              />
              {/* Top 2 */}
              <circle
                cx="88"
                cy="88"
                r={ringRadius}
                stroke="#22C55E"
                strokeWidth={hoveredSlice === 'top2' ? 16 : 13}
                strokeLinecap="round"
                strokeDasharray={`${chartsMounted ? seg1 : 0} ${cCircumference}`}
                strokeDashoffset={0}
                transform="rotate(-90 88 88)"
                onMouseEnter={() => setHoveredSlice('top2')}
                onMouseLeave={() => setHoveredSlice(null)}
                className={`transition-all duration-500 cursor-pointer ${
                  hoveredSlice && hoveredSlice !== 'top2' ? 'opacity-35' : 'opacity-100'
                }`}
                fill="none"
              />
              {/* Mid 2 */}
              <circle
                cx="88"
                cy="88"
                r={ringRadius}
                className={`stroke-[#0B1B10] dark:stroke-stone-200 transition-all duration-500 cursor-pointer ${
                  hoveredSlice && hoveredSlice !== 'mid2' ? 'opacity-35' : 'opacity-100'
                }`}
                strokeWidth={hoveredSlice === 'mid2' ? 16 : 13}
                strokeLinecap="round"
                strokeDasharray={`${chartsMounted ? seg2 : 0} ${cCircumference}`}
                strokeDashoffset={-rawDash1}
                transform="rotate(-90 88 88)"
                onMouseEnter={() => setHoveredSlice('mid2')}
                onMouseLeave={() => setHoveredSlice(null)}
                fill="none"
              />
              {/* Other */}
              <circle
                cx="88"
                cy="88"
                r={ringRadius}
                stroke="#B8FF3B"
                strokeWidth={hoveredSlice === 'rest' ? 16 : 13}
                strokeLinecap="round"
                strokeDasharray={`${chartsMounted ? seg3 : 0} ${cCircumference}`}
                strokeDashoffset={-(rawDash1 + rawDash2)}
                transform="rotate(-90 88 88)"
                onMouseEnter={() => setHoveredSlice('rest')}
                onMouseLeave={() => setHoveredSlice(null)}
                className={`transition-all duration-500 cursor-pointer ${
                  hoveredSlice && hoveredSlice !== 'rest' ? 'opacity-35' : 'opacity-100'
                }`}
                fill="none"
              />
            </svg>
            <div className="absolute inset-0 flex flex-col items-center justify-center pointer-events-none px-4 text-center">
              <span className="text-2xl font-bold tracking-tight text-[#111813] dark:text-white leading-none tabular-nums">
                {activeCenterMetric.value}
              </span>
              <span className="text-[11px] font-medium text-[#6D7E71] dark:text-stone-400 mt-1 truncate max-w-[100px]">
                {activeCenterMetric.sub}
              </span>
            </div>
          </div>

          <div className="grid grid-cols-3 gap-1.5 pt-2 border-t border-[#EEF3EE] dark:border-[#233227] text-[11px]">
            <button
              type="button"
              onMouseEnter={() => setHoveredSlice('top2')}
              onMouseLeave={() => setHoveredSlice(null)}
              className="flex flex-col items-start p-1.5 rounded-lg hover:bg-[#F4F7F4] dark:hover:bg-[#202820] transition-colors cursor-pointer"
            >
              <span className="flex items-center space-x-1.5 text-[#6D7E71] dark:text-stone-400 font-medium">
                <span className="w-2 h-2 rounded-full bg-[#22C55E]" />
                <span>Top 2</span>
              </span>
              <span className="font-bold text-[#111813] dark:text-white tabular-nums mt-0.5 pl-3.5">
                {donutSplit.p1}%
              </span>
            </button>
            <button
              type="button"
              onMouseEnter={() => setHoveredSlice('mid2')}
              onMouseLeave={() => setHoveredSlice(null)}
              className="flex flex-col items-start p-1.5 rounded-lg hover:bg-[#F4F7F4] dark:hover:bg-[#202820] transition-colors cursor-pointer"
            >
              <span className="flex items-center space-x-1.5 text-[#6D7E71] dark:text-stone-400 font-medium">
                <span className="w-2 h-2 rounded-full bg-[#0B1B10] dark:bg-stone-200" />
                <span>Mid 2</span>
              </span>
              <span className="font-bold text-[#111813] dark:text-white tabular-nums mt-0.5 pl-3.5">
                {donutSplit.p2}%
              </span>
            </button>
            <button
              type="button"
              onMouseEnter={() => setHoveredSlice('rest')}
              onMouseLeave={() => setHoveredSlice(null)}
              className="flex flex-col items-start p-1.5 rounded-lg hover:bg-[#F4F7F4] dark:hover:bg-[#202820] transition-colors cursor-pointer"
            >
              <span className="flex items-center space-x-1.5 text-[#6D7E71] dark:text-stone-400 font-medium">
                <span className="w-2 h-2 rounded-full bg-[#B8FF3B]" />
                <span>Other</span>
              </span>
              <span className="font-bold text-[#111813] dark:text-white tabular-nums mt-0.5 pl-3.5">
                {donutSplit.p3}%
              </span>
            </button>
          </div>
        </div>
      </div>

      {/* ── BOTTOM ROW: CLEAN WHITE QUOTA CARDS & NUTRITION HIGHLIGHT ── */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-stretch">
        <div className="lg:col-span-8 flex flex-col justify-between gap-4">
          {/* Daily Meal AI Scans Widget */}
          <div className="rounded-[22px] p-5 sm:p-6 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] hover-card-lift flex items-center justify-between gap-4">
            <div className="flex items-center space-x-4 min-w-0">
              <div className="w-11 h-11 rounded-full bg-[#F1F7ED] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] flex items-center justify-center shrink-0">
                <Camera className="w-5 h-5" strokeWidth={1.9} />
              </div>
              <div className="min-w-0">
                <div className="flex items-center gap-2 flex-wrap">
                  <h4 className="text-[15px] font-bold tracking-tight text-[#0B1B10] dark:text-white">
                    {language === 'id' ? 'Pemindaian Foto Makanan' : 'Daily Meal Photo Scans'}
                  </h4>
                  <span className="px-2.5 py-0.5 rounded-full bg-[#F1F7ED] dark:bg-[#163220] text-[#15803D] dark:text-[#B8FF3B] text-[11px] font-semibold tabular-nums">
                    3 / day Free
                  </span>
                </div>
                <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] mt-1 leading-relaxed">
                  {language === 'id'
                    ? 'Reset otomatis setiap hari UTC · Tanpa batas untuk Calora Pro'
                    : 'Resets daily at UTC midnight · Unlimited access on Calora Pro'}
                </p>
              </div>
            </div>

            <div className="hidden sm:flex items-center px-3 py-1.5 rounded-full bg-[#F1F7ED] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] text-xs font-semibold shrink-0">
              <span>Gemini 2.5</span>
            </div>
          </div>

          {/* Weekly Nutrition Insights Widget */}
          <div className="rounded-[22px] p-5 sm:p-6 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] hover-card-lift flex items-center justify-between gap-4">
            <div className="flex items-center space-x-4 min-w-0">
              <div className="w-11 h-11 rounded-full bg-[#F1F7ED] dark:bg-[#163220] text-[#15803D] dark:text-[#B8FF3B] flex items-center justify-center shrink-0">
                <Sparkles className="w-5 h-5" strokeWidth={1.9} />
              </div>
              <div className="min-w-0">
                <div className="flex items-center gap-2 flex-wrap">
                  <h4 className="text-[15px] font-bold tracking-tight text-[#0B1B10] dark:text-white">
                    {language === 'id' ? 'Laporan Wawasan Nutrisi Mingguan' : 'Weekly Nutrition Insights'}
                  </h4>
                  <span className="px-2.5 py-0.5 rounded-full bg-[#F4F7F4] dark:bg-[#202820] text-[#5E6D61] dark:text-[#4ADE80] text-[11px] font-semibold tabular-nums">
                    1 / week Free
                  </span>
                </div>
                <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] mt-1 leading-relaxed">
                  {language === 'id'
                    ? 'Siklus mingguan ISO · Ringkasan makro & progres otomatis'
                    : 'ISO weekly reset · Automated personalized macro & calorie review'}
                </p>
              </div>
            </div>

            <div className="hidden sm:flex items-center space-x-1.5 px-3 py-1.5 rounded-full bg-[#EBF7EA] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] text-xs font-semibold shrink-0">
              <CheckCircle2 className="w-3.5 h-3.5" />
              <span>{language === 'id' ? 'Aktif' : 'Active'}</span>
            </div>
          </div>
        </div>

        {/* Right Clean White Highlight Action Card */}
        <div className="lg:col-span-4 rounded-[22px] p-6 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] hover-card-lift flex flex-col justify-between space-y-5">
          <div className="space-y-3">
            <div className="flex items-center justify-between">
              <span className="text-xs font-bold uppercase tracking-wider text-[#15803D] dark:text-[#4ADE80]">
                {language === 'id' ? 'Sorotan Nutrisi' : 'Nutrition Highlight'}
              </span>
              <span className="text-xs font-bold tabular-nums text-[#0B1B10] dark:text-white">
                {highProteinPct}%
              </span>
            </div>
            <div>
              <h3 className="text-xl font-bold tracking-tight text-[#0B1B10] dark:text-white">
                {language === 'id' ? 'Fokus Tinggi Protein' : 'High-Protein Focus'}
              </h3>
              <p className="text-sm font-semibold text-[#15803D] dark:text-[#4ADE80] mt-0.5 tabular-nums">
                {highProteinCount} {language === 'id' ? 'menu terverifikasi' : 'verified foods'} &ge; 20g protein
              </p>
            </div>
            <div className="h-2 rounded-full bg-[#EDF4ED] dark:bg-[#1E3323] overflow-hidden">
              <div
                style={{ width: `${Math.max(6, highProteinPct)}%` }}
                className="h-full rounded-full bg-[#16A34A] dark:bg-[#22C55E] transition-[width] duration-500"
              />
            </div>
            <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] leading-relaxed">
              {language === 'id'
                ? 'Menu utama terkurasi menjaga pelacakan kalori dan makro tetap akurat di aplikasi mobile.'
                : 'Curated anchor dishes keep mobile calorie & macro tracking consistent across daily meals.'}
            </p>
          </div>

          <button
            type="button"
            onClick={handleExportCsv}
            className="w-full py-3 rounded-[12px] bg-[#0B1B10] hover:bg-[#152D1C] dark:bg-[#B8FF3B] dark:text-[#0C2417] text-white text-sm font-semibold flex items-center justify-center space-x-2 cursor-pointer transition-colors"
          >
            <Download className="w-4 h-4" />
            <span>{language === 'id' ? 'Ekspor CSV Analitik' : 'Export Analytics CSV'}</span>
          </button>
        </div>
      </div>
    </div>
  );
};
