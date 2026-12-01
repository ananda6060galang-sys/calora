import React from 'react';
import { ChevronLeft, ChevronRight } from 'lucide-react';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';

interface PaginationProps {
  currentPage: number;
  totalPages: number;
  totalEntries: number;
  pageSize: number;
  onPageChange: (page: number) => void;
  onPageSizeChange?: (size: number) => void;
  pageSizeOptions?: number[];
  itemLabel?: string;
  compact?: boolean;
}

export const Pagination: React.FC<PaginationProps> = ({
  currentPage,
  totalPages,
  totalEntries,
  pageSize,
  onPageChange,
  onPageSizeChange,
  pageSizeOptions = [5, 10, 20],
  itemLabel,
  compact = false,
}) => {
  const { language, t } = useThemeLanguage();

  const safePage = Math.min(Math.max(1, currentPage), Math.max(1, totalPages));
  const startEntry = totalEntries === 0 ? 0 : (safePage - 1) * pageSize + 1;
  const endEntry = Math.min(safePage * pageSize, totalEntries);

  // Build compact page number list with ellipsis for > 5 pages
  const getPageNumbers = (): (number | '...')[] => {
    if (totalPages <= 5) {
      return Array.from({ length: totalPages }, (_, i) => i + 1);
    }
    const pages: (number | '...')[] = [1];
    if (safePage > 3) pages.push('...');
    const start = Math.max(2, safePage - 1);
    const end = Math.min(totalPages - 1, safePage + 1);
    for (let p = start; p <= end; p++) pages.push(p);
    if (safePage < totalPages - 2) pages.push('...');
    pages.push(totalPages);
    return pages;
  };

  return (
    <div
      className={`border-t border-[#E3EAE5] dark:border-[#2A342B] flex flex-wrap items-center justify-between gap-4 select-none ${
        compact ? 'px-1 pt-4 mt-3 text-xs' : 'px-6 py-4 bg-[#FAFBF9] dark:bg-[#141A15]/60 text-[13px]'
      } text-[#526056] dark:text-stone-400`}
    >
      {/* Left: Clear Entry Summary */}
      <div className="tabular-nums">
        {language === 'id' ? 'Menampilkan' : 'Showing'}{' '}
        <span className="font-bold text-[#111813] dark:text-white">
          {startEntry}-{endEntry}
        </span>{' '}
        {language === 'id' ? 'dari' : 'of'}{' '}
        <span className="font-bold text-[#111813] dark:text-white">
          {totalEntries}
        </span>
        {itemLabel ? ` ${itemLabel}` : ''}
      </div>

      {/* Right: Optional Rows Per Page + Page Controls */}
      <div className="flex items-center gap-3 flex-wrap">
        {onPageSizeChange && (
          <label className="flex items-center gap-2 text-xs font-medium">
            <span>{t('rowsText') || (language === 'id' ? 'Baris:' : 'Rows:')}</span>
            <select
              value={pageSize}
              onChange={(e) => onPageSizeChange(Number(e.target.value))}
              className="h-8 px-2.5 rounded-[9px] bg-white dark:bg-[#181E19] border border-[#DCE5DD] dark:border-[#2A342B] text-xs font-semibold text-[#111813] dark:text-stone-200 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/50 cursor-pointer"
            >
              {pageSizeOptions.map((opt) => (
                <option key={opt} value={opt}>
                  {opt}
                </option>
              ))}
            </select>
          </label>
        )}

        <div className="flex items-center gap-1.5">
          <button
            type="button"
            onClick={() => onPageChange(Math.max(1, safePage - 1))}
            disabled={safePage <= 1}
            aria-label="Previous page"
            className="w-8 h-8 rounded-[9px] bg-white dark:bg-[#181E19] border border-[#DCE5DD] dark:border-[#2A342B] flex items-center justify-center text-[#526056] dark:text-stone-300 hover:bg-[#EDF4ED] dark:hover:bg-[#202820] hover:text-[#111813] dark:hover:text-white disabled:opacity-35 disabled:cursor-not-allowed transition-colors cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/50"
          >
            <ChevronLeft className="w-4 h-4 stroke-[2]" />
          </button>

          {getPageNumbers().map((item, index) =>
            item === '...' ? (
              <span
                key={`ellipsis-${index}`}
                className="w-6 text-center text-xs font-semibold text-[#8CA693]"
              >
                ...
              </span>
            ) : (
              <button
                key={item}
                type="button"
                onClick={() => onPageChange(item)}
                aria-current={item === safePage ? 'page' : undefined}
                className={`min-w-[32px] h-8 px-2 rounded-[9px] text-xs font-bold tabular-nums transition-all cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/50 ${
                  item === safePage
                    ? 'bg-[#0E2315] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] shadow-xs'
                    : 'bg-white dark:bg-[#181E19] border border-[#DCE5DD] dark:border-[#2A342B] text-[#526056] dark:text-stone-300 hover:bg-[#EDF4ED] dark:hover:bg-[#202820] hover:text-[#111813] dark:hover:text-white'
                }`}
              >
                {item}
              </button>
            )
          )}

          <button
            type="button"
            onClick={() => onPageChange(Math.min(totalPages, safePage + 1))}
            disabled={safePage >= totalPages}
            aria-label="Next page"
            className="w-8 h-8 rounded-[9px] bg-white dark:bg-[#181E19] border border-[#DCE5DD] dark:border-[#2A342B] flex items-center justify-center text-[#526056] dark:text-stone-300 hover:bg-[#EDF4ED] dark:hover:bg-[#202820] hover:text-[#111813] dark:hover:text-white disabled:opacity-35 disabled:cursor-not-allowed transition-colors cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/50"
          >
            <ChevronRight className="w-4 h-4 stroke-[2]" />
          </button>
        </div>
      </div>
    </div>
  );
};
