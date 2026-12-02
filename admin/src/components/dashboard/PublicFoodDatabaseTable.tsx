import React, { useState, useMemo } from 'react';
import { useAdmin } from '../../context/AdminContext';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';
import { Food, FoodRequest, FoodRequestStatus } from '../../types';
import { Pagination } from '../ui/Pagination';
import { ChevronDown, Pencil, Eye } from 'lucide-react';
import { formatLocaleDate } from '../../lib/utils';

interface PublicFoodDatabaseTableProps {
  onOpenFoodModal?: () => void;
  onEditFood?: (food: Food) => void;
  onOpenRequestModal?: (req: FoodRequest) => void;
}

type UnifiedRow = {
  id: string;
  title: string;
  subtitle: string;
  category: string;
  energy: number;
  protein: number;
  carbs: number;
  fat: number;
  status: FoodRequestStatus | 'published';
  dateStr?: string;
  rawFood?: Food;
  rawRequest?: FoodRequest;
};

export const PublicFoodDatabaseTable: React.FC<PublicFoodDatabaseTableProps> = ({
  onEditFood,
  onOpenRequestModal,
}) => {
  const { foods, requests, searchQuery } = useAdmin();
  const { language } = useThemeLanguage();

  const [statusFilter, setStatusFilter] = useState<'all' | 'pending' | 'needs_revision' | 'approved' | 'published'>('all');
  const [isStatusMenuOpen, setIsStatusMenuOpen] = useState(false);
  const [currentPage, setCurrentPage] = useState(1);
  const pageSize = 4;

  const unifiedRows = useMemo<UnifiedRow[]>(() => {
    const reqRows: UnifiedRow[] = requests.map((r) => ({
      id: `req-${r.id}`,
      title: r.food_name,
      subtitle: `${r.submitter_name || (language === 'id' ? 'Pengajuan User' : 'User Request')} · ${r.protein_g}P ${r.carbs_g}C ${r.fat_g}F`,
      category: r.category_name || r.category || 'General',
      energy: r.calories,
      protein: r.protein_g,
      carbs: r.carbs_g,
      fat: r.fat_g,
      status: r.status,
      dateStr: r.created_at,
      rawRequest: r,
    }));

    const foodRows: UnifiedRow[] = foods.slice(0, 20).map((f) => ({
      id: `food-${f.id}`,
      title: f.name,
      subtitle: `${f.source === 'user_approved' ? 'Community' : 'Public Catalog'} · ${f.protein_g}g Protein`,
      category: f.category || 'General',
      energy: f.calories,
      protein: f.protein_g,
      carbs: f.carbs_g,
      fat: f.fat_g,
      status: 'published',
      dateStr: f.created_at,
      rawFood: f,
    }));

    const sortedReqs = [...reqRows].sort((a, b) => {
      if (a.status === 'pending' && b.status !== 'pending') return -1;
      if (b.status === 'pending' && a.status !== 'pending') return 1;
      return 0;
    });

    return [...sortedReqs, ...foodRows];
  }, [foods, requests, language]);

  const filteredRows = useMemo(() => {
    const q = searchQuery.toLowerCase().trim();
    return unifiedRows.filter((row) => {
      const matchesStatus = statusFilter === 'all' || row.status === statusFilter;
      const matchesSearch =
        !q ||
        row.title.toLowerCase().includes(q) ||
        row.category.toLowerCase().includes(q) ||
        row.subtitle.toLowerCase().includes(q);
      return matchesStatus && matchesSearch;
    });
  }, [unifiedRows, statusFilter, searchQuery]);

  const totalPages = Math.max(1, Math.ceil(filteredRows.length / pageSize));
  const safePage = Math.min(currentPage, totalPages);
  const visibleRows = filteredRows.slice((safePage - 1) * pageSize, safePage * pageSize);

  const getInitials = (name: string) => {
    const parts = name.trim().split(/\s+/);
    if (parts.length >= 2) return (parts[0][0] + parts[1][0]).toUpperCase();
    return name.slice(0, 2).toUpperCase();
  };

  const getSparkPoints = (p: number, c: number, f: number, kcal: number) => {
    const maxMacro = Math.max(p, c, f, 10);
    const y1 = 18 - Math.round((p / maxMacro) * 14);
    const y2 = 18 - Math.round((c / maxMacro) * 14);
    const y3 = 18 - Math.round((f / maxMacro) * 14);
    const y4 = 18 - Math.min(14, Math.round((kcal / 500) * 14));
    return `2,${y1} 16,${Math.round((y1 + y2) / 2)} 30,${y2} 44,${y3} 58,${y4}`;
  };

  const statusLabels: Record<'all' | 'pending' | 'needs_revision' | 'approved' | 'published', string> = {
    all: language === 'id' ? 'Semua Status' : 'All Status',
    pending: language === 'id' ? 'Menunggu' : 'Pending',
    needs_revision: language === 'id' ? 'Butuh Revisi' : 'Needs Revision',
    approved: language === 'id' ? 'Disetujui' : 'Approved',
    published: language === 'id' ? 'Terbit' : 'Published',
  };

  return (
    <div className="rounded-[22px] p-6 bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] hover-card-lift flex flex-col justify-between h-full select-none">
      <div>
        <div className="flex items-center justify-between gap-3 mb-4">
          <h3 className="text-base sm:text-[17px] font-bold text-[#111813] dark:text-[#F3F5EF] tracking-tight">
            {language === 'id' ? 'Makanan & Antrean Terbaru' : 'Recent Foods & Queue'}
          </h3>

          <div className="relative">
            <button
              type="button"
              onClick={() => setIsStatusMenuOpen((v) => !v)}
              className="px-3.5 py-1.5 rounded-[10px] bg-[#0B1B10] dark:bg-[#163220] text-white text-xs font-semibold flex items-center space-x-1.5 hover:bg-[#152D1C] transition-colors cursor-pointer"
            >
              <span>{statusLabels[statusFilter]}</span>
              <ChevronDown className="w-3.5 h-3.5 text-[#A3B8A8]" />
            </button>

            {isStatusMenuOpen && (
              <div className="absolute right-0 mt-1.5 w-40 bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] rounded-2xl shadow-xl py-1.5 z-30 text-xs font-medium">
                {(['all', 'pending', 'needs_revision', 'approved', 'published'] as const).map((key) => (
                  <button
                    key={key}
                    type="button"
                    onClick={() => {
                      setStatusFilter(key);
                      setCurrentPage(1);
                      setIsStatusMenuOpen(false);
                    }}
                    className={`w-full text-left px-3.5 py-2 hover:bg-[#EDF4ED] dark:hover:bg-[#202820] cursor-pointer ${
                      statusFilter === key
                        ? 'font-bold text-[#15803D] dark:text-[#B8FF3B]'
                        : 'text-[#111813] dark:text-stone-300'
                    }`}
                  >
                    {statusLabels[key]}
                  </button>
                ))}
              </div>
            )}
          </div>
        </div>

        <div className="overflow-x-auto scrollbar-wide">
          <table className="w-full text-left border-collapse text-sm min-w-[600px]">
            <thead>
              <tr className="border-b border-[#E3EAE5] dark:border-[#2A342B] text-[11px] font-semibold text-[#6D7E71] dark:text-stone-400">
                <th className="py-2.5 pr-3">{language === 'id' ? 'Item Makanan' : 'Food Item'}</th>
                <th className="py-2.5 px-3">{language === 'id' ? 'Kategori' : 'Category'}</th>
                <th className="py-2.5 px-3">{language === 'id' ? 'Energi' : 'Energy'}</th>
                <th className="py-2.5 px-3">{language === 'id' ? 'Tren Makro' : 'Macro Trend'}</th>
                <th className="py-2.5 px-3">{language === 'id' ? 'Status' : 'Status'}</th>
                <th className="py-2.5 pl-3 text-right">{language === 'id' ? 'Ditambahkan' : 'Added'}</th>
              </tr>
            </thead>
            <tbody
              key={`${statusFilter}-${safePage}`}
              className="divide-y divide-[#EEF3EE] dark:divide-[#233025] animate-row-in"
            >
              {visibleRows.length === 0 ? (
                <tr>
                  <td colSpan={6} className="py-10 text-center text-xs text-stone-400">
                    {language === 'id' ? 'Tidak ada data ditemukan' : 'No matching records'}
                  </td>
                </tr>
              ) : (
                visibleRows.map((row, rowIdx) => {
                  const isAmber = row.status === 'pending' || row.status === 'needs_revision';
                  const isGreen = row.status === 'approved';
                  const strokeColor = row.fat > row.protein && row.fat > 10 ? '#DC2626' : '#16A34A';

                  return (
                    <tr
                      key={row.id}
                      onClick={() => {
                        if (row.rawRequest && onOpenRequestModal) {
                          onOpenRequestModal(row.rawRequest);
                        } else if (row.rawFood && onEditFood) {
                          onEditFood(row.rawFood);
                        }
                      }}
                      className="h-[60px] hover:bg-[#F7FAF7] dark:hover:bg-white/[0.02] transition-colors cursor-pointer group"
                    >
                      <td className="py-2 pr-3">
                        <div className="flex items-center space-x-3">
                          <div
                            className={`w-9 h-9 rounded-full flex items-center justify-center text-[11px] font-bold shrink-0 ${
                              isGreen
                                ? 'bg-[#DCFCE7] text-[#15803D] dark:bg-emerald-950/60 dark:text-emerald-300'
                                : 'bg-[#F1F5F2] text-[#111813] dark:bg-[#222D24] dark:text-stone-200'
                            }`}
                          >
                            {getInitials(row.title)}
                          </div>
                          <div className="min-w-0">
                            <p className="text-[13.5px] font-bold text-[#111813] dark:text-white truncate max-w-[180px] group-hover:text-[#15803D] dark:group-hover:text-[#B8FF3B]">
                              {row.title}
                            </p>
                            <p className="text-[11px] text-[#6D7E71] dark:text-stone-400 truncate max-w-[200px]">
                              {row.subtitle}
                            </p>
                          </div>
                        </div>
                      </td>

                      <td className="py-2 px-3 text-xs font-medium text-[#111813] dark:text-stone-200">
                        {row.category}
                      </td>

                      <td className="py-2 px-3 text-xs font-bold tabular-nums text-[#111813] dark:text-white">
                        {row.energy} kcal
                      </td>

                      <td className="py-2 px-3">
                        <svg width="60" height="22" viewBox="0 0 60 22" fill="none" className="overflow-visible">
                          <polyline
                            pathLength={100}
                            points={getSparkPoints(row.protein, row.carbs, row.fat, row.energy)}
                            stroke={strokeColor}
                            strokeWidth="1.8"
                            strokeLinecap="round"
                            strokeLinejoin="round"
                            fill="none"
                            style={{ animationDelay: `${rowIdx * 35}ms` }}
                            className="animate-svg-draw"
                          />
                        </svg>
                      </td>

                      <td className="py-2 px-3">
                        <span
                          className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-[11px] font-semibold ${
                            isAmber
                              ? 'bg-[#F3F5F3] text-[#3F4E43] dark:bg-[#202821] dark:text-stone-300'
                              : isGreen
                              ? 'bg-[#DCFCE7] text-[#15803D] dark:bg-emerald-950/50 dark:text-emerald-300'
                              : 'bg-[#F1F5F2] text-[#526056] dark:bg-[#222D24] dark:text-stone-300'
                          }`}
                        >
                          {row.status === 'pending'
                            ? language === 'id'
                              ? 'Menunggu'
                              : 'Pending'
                            : row.status === 'needs_revision'
                            ? language === 'id'
                              ? 'Butuh Revisi'
                              : 'Needs Revision'
                            : row.status === 'approved'
                            ? language === 'id'
                              ? 'Disetujui'
                              : 'Approved'
                            : row.status === 'rejected'
                            ? language === 'id'
                              ? 'Ditolak'
                              : 'Rejected'
                            : language === 'id'
                            ? 'Terbit'
                            : 'Published'}
                        </span>
                      </td>

                      <td className="py-2 pl-3 text-right text-xs text-[#6D7E71] dark:text-stone-400">
                        <div className="inline-flex items-center space-x-2">
                          <span>{row.dateStr ? formatLocaleDate(row.dateStr, language) : 'Sep 16'}</span>
                          <span className="opacity-0 group-hover:opacity-100 transition-opacity text-[#15803D] dark:text-[#B8FF3B]">
                            {row.rawRequest ? <Eye className="w-3.5 h-3.5" /> : <Pencil className="w-3.5 h-3.5" />}
                          </span>
                        </div>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>

      {totalPages > 1 && (
        <Pagination
          currentPage={safePage}
          totalPages={totalPages}
          totalEntries={filteredRows.length}
          pageSize={pageSize}
          onPageChange={setCurrentPage}
          itemLabel={language === 'id' ? 'entri' : 'entries'}
          compact={true}
        />
      )}
    </div>
  );
};
