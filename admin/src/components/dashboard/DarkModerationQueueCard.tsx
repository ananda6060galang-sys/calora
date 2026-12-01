import React, { useState, useMemo } from 'react';
import { useAdmin } from '../../context/AdminContext';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';
import { Link } from 'react-router-dom';
import { ChevronDown, HelpCircle } from 'lucide-react';

export const DarkModerationQueueCard: React.FC = () => {
  const { foods, categories } = useAdmin();
  const { language } = useThemeLanguage();
  const [selectedCluster, setSelectedCluster] = useState<'top2' | 'all' | 'snacks'>('top2');

  const mixMetrics = useMemo(() => {
    const counts: Record<string, number> = {};
    foods.forEach((f) => {
      const cat = f.category || 'General';
      counts[cat] = (counts[cat] || 0) + 1;
    });
    const sorted = Object.entries(counts).sort((a, b) => b[1] - a[1]);
    const total = Math.max(foods.length, 1);

    const first = sorted[0] || ['Meat', 10];
    const second = sorted[1] || ['Rice', 8];
    const combinedCount = first[1] + second[1];
    const combinedPct = Math.round((combinedCount / total) * 100);

    if (selectedCluster === 'snacks' && sorted[2]) {
      return {
        label: sorted[2][0],
        pct: Math.round((sorted[2][1] / total) * 100),
        detail: `${sorted[2][1]} ${language === 'id' ? 'dari' : 'of'} ${total} ${language === 'id' ? 'menu katalog' : 'catalog foods'}`,
      };
    }

    if (selectedCluster === 'all') {
      return {
        label: `${categories.length} ${language === 'id' ? 'Kategori' : 'Categories'}`,
        pct: 100,
        detail: `${total} ${language === 'id' ? 'total menu terverifikasi' : 'total verified catalog foods'}`,
      };
    }

    return {
      label: `${first[0]} & ${second[0]}`,
      pct: combinedPct,
      detail: `${combinedCount} ${language === 'id' ? 'dari' : 'of'} ${total} ${language === 'id' ? 'menu katalog' : 'catalog foods'}`,
    };
  }, [foods, categories.length, selectedCluster, language]);

  return (
    <div className="rounded-[22px] p-6 bg-[#0B1B10] text-white border border-white/[0.06] hover-card-lift flex flex-col justify-between h-full select-none relative overflow-hidden min-h-[300px]">
      {/* Header Row */}
      <div className="flex items-center justify-between gap-2 z-10">
        <h3 className="text-base sm:text-[17px] font-bold tracking-tight text-white">
          {language === 'id' ? 'Komposisi Kategori' : 'Category Mix'}
        </h3>

        <button
          type="button"
          onClick={() =>
            setSelectedCluster((prev) =>
              prev === 'top2' ? 'snacks' : prev === 'snacks' ? 'all' : 'top2'
            )
          }
          className="px-3.5 py-1.5 rounded-[10px] bg-white text-[#0B1B10] text-xs font-bold flex items-center space-x-1 hover:bg-[#B8FF3B] transition-colors cursor-pointer shrink-0"
        >
          <span>
            {selectedCluster === 'all'
              ? `${language === 'id' ? 'Semua' : 'All'} (${categories.length})`
              : selectedCluster === 'snacks'
              ? 'Top 3'
              : 'Top 2'}
          </span>
          <ChevronDown className="w-3.5 h-3.5" />
        </button>
      </div>

      {/* Faceted Botanical Polygon SVG Cluster (Figma match + smooth center-pivoted hover) */}
      <div className="relative flex-1 flex items-center justify-center my-3">
        <svg viewBox="0 0 280 185" className="w-full h-44 max-w-[280px]" aria-hidden="true">
          <polygon
            points="44,44 96,36 108,82 72,102 32,80"
            fill="#14532D"
            stroke="rgba(255,255,255,0.08)"
            strokeWidth="1"
            className="svg-facet hover:brightness-125 hover:scale-[1.03] cursor-pointer"
            onClick={() => setSelectedCluster('all')}
          />
          <polygon
            points="116,22 178,12 204,54 176,84 126,72"
            fill="#16A34A"
            stroke="rgba(255,255,255,0.08)"
            strokeWidth="1"
            className="svg-facet hover:brightness-115 hover:scale-[1.03] cursor-pointer"
            onClick={() => setSelectedCluster('top2')}
          />
          <polygon
            points="196,46 250,40 264,88 228,118 190,94"
            fill="#15803D"
            stroke="rgba(255,255,255,0.08)"
            strokeWidth="1"
            className="svg-facet hover:brightness-120 hover:scale-[1.03] cursor-pointer"
            onClick={() => setSelectedCluster('snacks')}
          />
          <polygon
            points="64,98 118,86 132,140 88,162 50,136"
            fill="#166534"
            stroke="rgba(255,255,255,0.08)"
            strokeWidth="1"
            className="svg-facet hover:brightness-120 hover:scale-[1.03] cursor-pointer"
            onClick={() => setSelectedCluster('top2')}
          />
          <polygon
            points="126,102 184,96 202,148 164,174 116,150"
            fill="#22C55E"
            stroke="rgba(255,255,255,0.12)"
            strokeWidth="1"
            className="svg-facet hover:brightness-115 hover:scale-[1.03] cursor-pointer"
            onClick={() => setSelectedCluster('top2')}
          />
          <polygon
            points="198,110 246,106 262,150 226,176 188,154"
            fill="#15803D"
            stroke="rgba(255,255,255,0.08)"
            strokeWidth="1"
            className="svg-facet hover:brightness-120 hover:scale-[1.03] cursor-pointer"
            onClick={() => setSelectedCluster('all')}
          />
        </svg>

        {/* Single Botanical Dark Tooltip Overlay */}
        <div
          key={selectedCluster}
          className="absolute left-2 sm:left-3 bottom-3 px-4 py-3 rounded-[14px] bg-[#0B1B10]/95 border border-white/15 shadow-xl min-w-[184px]"
        >
          <div className="flex items-center justify-between space-x-3">
            <span className="text-xs font-bold text-white">{mixMetrics.label}</span>
            <span className="text-xs font-bold text-[#22C55E] tabular-nums">
              {mixMetrics.pct}%
            </span>
          </div>
          <p className="text-[11px] text-[#A3B8A8] mt-1 font-medium">
            {mixMetrics.detail}
          </p>
        </div>
      </div>

      {/* Footer Help Circle */}
      <div className="flex items-center justify-between pt-2 z-10">
        <Link
          to="/categories"
          title={language === 'id' ? 'Lihat rincian kategori' : 'View category breakdown'}
          className="w-7 h-7 rounded-full bg-[#152D1C] border border-white/10 text-[#A3B8A8] hover:text-[#B8FF3B] flex items-center justify-center transition-colors"
        >
          <HelpCircle className="w-3.5 h-3.5" />
        </Link>

        <Link
          to="/categories"
          className="text-xs font-semibold text-[#A3B8A8] hover:text-[#B8FF3B] transition-colors"
        >
          {language === 'id' ? 'Kelola Taksonomi' : 'Manage Taxonomy'}
        </Link>
      </div>
    </div>
  );
};
