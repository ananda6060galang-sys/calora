import React, { useState, useMemo } from 'react';
import { useAdmin } from '../context/AdminContext';
import { useThemeLanguage } from '../context/ThemeLanguageContext';
import { AdminHeader } from '../components/layout/AdminHeader';
import { Pagination } from '../components/ui/Pagination';
import { CategoryModal } from '../components/modals/CategoryModal';
import { BulkDeleteCategoryModal } from '../components/modals/BulkDeleteCategoryModal';
import { FoodCategory } from '../types';
import {
  Folder,
  Pencil,
  Trash2,
  ChevronUp,
  ChevronDown,
  ChevronsUpDown,
  CheckCircle2,
  Layers,
  Check,
  Minus,
} from 'lucide-react';

type SortField = 'name' | 'itemCount' | 'created_at';
type SortOrder = 'asc' | 'desc';

export const Categories: React.FC = () => {
  const { categories, foods, deleteCategory, deleteCategories, searchQuery } = useAdmin();
  const { t, language } = useThemeLanguage();

  const [searchTerm, setSearchTerm] = useState('');
  const [filterType, setFilterType] = useState<'all' | 'in_use' | 'empty'>('all');
  const [sortField, setSortField] = useState<SortField>('itemCount');
  const [sortOrder, setSortOrder] = useState<SortOrder>('desc');
  const [currentPage, setCurrentPage] = useState(1);
  const pageSize = 10;
  const [selectedIds, setSelectedIds] = useState<string[]>([]);
  const [isBulkDeleteModalOpen, setIsBulkDeleteModalOpen] = useState(false);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [selectedCategory, setSelectedCategory] = useState<FoodCategory | null>(null);

  const handleOpenAdd = () => {
    setSelectedCategory(null);
    setIsModalOpen(true);
  };

  const handleEdit = (category: FoodCategory) => {
    setSelectedCategory(category);
    setIsModalOpen(true);
  };

  const handleDelete = async (category: FoodCategory) => {
    const count = foods.filter(
      (f) => f.category === category.name || f.category_id === category.id
    ).length;

    if (count > 0) {
      alert(`Cannot delete category "${category.name}" because it contains ${count} food items.`);
      return;
    }

    if (window.confirm(`${t('confirmDeleteCat')} (${category.name})`)) {
      await deleteCategory(category.id);
    }
  };

  const handleSort = (field: SortField) => {
    if (sortField === field) {
      setSortOrder(sortOrder === 'asc' ? 'desc' : 'asc');
    } else {
      setSortField(field);
      setSortOrder('asc');
    }
  };

  const enrichedCategories = useMemo(() => {
    return categories.map((cat) => {
      const count = foods.filter(
        (f) => f.category === cat.name || f.category_id === cat.id
      ).length;
      return {
        ...cat,
        itemCount: count,
      };
    });
  }, [categories, foods]);

  const processedCategories = useMemo(() => {
    const q = (searchTerm || searchQuery).toLowerCase().trim();
    return enrichedCategories
      .filter((cat) => {
        const matchesSearch =
          !q ||
          cat.name.toLowerCase().includes(q) ||
          cat.id.toLowerCase().includes(q);

        if (!matchesSearch) return false;

        if (filterType === 'in_use') return cat.itemCount > 0;
        if (filterType === 'empty') return cat.itemCount === 0;
        return true;
      })
      .sort((a, b) => {
        let comparison = 0;
        if (sortField === 'name') {
          comparison = a.name.localeCompare(b.name);
        } else if (sortField === 'itemCount') {
          comparison = a.itemCount - b.itemCount;
        } else if (sortField === 'created_at') {
          comparison = (a.created_at || '').localeCompare(b.created_at || '');
        }
        return sortOrder === 'asc' ? comparison : -comparison;
      });
  }, [enrichedCategories, searchTerm, searchQuery, filterType, sortField, sortOrder]);

  const totalEntries = processedCategories.length;
  const totalPages = Math.max(1, Math.ceil(totalEntries / pageSize));
  const validCurrentPage = Math.min(currentPage, totalPages);

  const paginatedCategories = useMemo(() => {
    const startIndex = (validCurrentPage - 1) * pageSize;
    return processedCategories.slice(startIndex, startIndex + pageSize);
  }, [processedCategories, validCurrentPage, pageSize]);

  const paginatedIds = useMemo(() => paginatedCategories.map((c) => c.id), [paginatedCategories]);
  const isAllPaginatedSelected =
    paginatedIds.length > 0 && paginatedIds.every((id) => selectedIds.includes(id));
  const isSomePaginatedSelected =
    paginatedIds.some((id) => selectedIds.includes(id)) && !isAllPaginatedSelected;

  const toggleSelect = (id: string) => {
    setSelectedIds((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id]
    );
  };

  const toggleSelectAll = () => {
    if (isAllPaginatedSelected) {
      setSelectedIds((prev) => prev.filter((id) => !paginatedIds.includes(id)));
    } else {
      setSelectedIds((prev) => Array.from(new Set([...prev, ...paginatedIds])));
    }
  };

  const selectedCategoriesForModal = useMemo(() => {
    return enrichedCategories.filter((c) => selectedIds.includes(c.id));
  }, [enrichedCategories, selectedIds]);

  const handleConfirmBulkDelete = async (categoryIdsToDelete: string[]) => {
    await deleteCategories(categoryIdsToDelete);
    setSelectedIds((prev) => prev.filter((id) => !categoryIdsToDelete.includes(id)));
  };

  const totalInUse = enrichedCategories.filter((c) => c.itemCount > 0).length;
  const totalEmpty = enrichedCategories.filter((c) => c.itemCount === 0).length;

  return (
    <div className="space-y-6 animate-fade-in font-sans pb-12">
      {/* ── HEADER WITH SEARCH ──────────────────────────────────────── */}
      <AdminHeader
        title={language === 'id' ? 'Kategori & Kuota AI' : 'Categories & AI Quota'}
        actionLabel={t('createNewCategory')}
        onAction={handleOpenAdd}
        showSearch={true}
        searchValue={searchTerm}
        onSearchChange={(val) => {
          setSearchTerm(val);
          setCurrentPage(1);
        }}
        searchPlaceholder={
          language === 'id'
            ? 'Cari kategori atau aturan kuota...'
            : 'Search categories or quota rules...'
        }
      />

      {/* ── 4-CARD CALORA PAGE 1 KPI ROW ───────────────────────────── */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-5">
        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {t('totalCategories')}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {categories.length}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#0B1B10] text-[#4ADE80] dark:bg-[#B8FF3B] dark:text-[#0C2417] flex items-center justify-center shrink-0">
            <Folder className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {t('inUseLabel')}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {totalInUse}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#EBF7EA] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] flex items-center justify-center shrink-0">
            <CheckCircle2 className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {t('emptyLabel')}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {totalEmpty}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#F4F7F4] dark:bg-[#202820] text-[#6F7E72] dark:text-[#98A89A] flex items-center justify-center shrink-0">
            <Minus className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Total Item Katalog' : 'Linked Foods'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {foods.length}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#F4F7F4] dark:bg-[#202820] text-[#3F4E43] dark:text-[#D4E2D5] flex items-center justify-center shrink-0">
            <Layers className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>
      </div>

      {/* ── PILL FILTERS MATCHING PAGE 1 ────────────────────────────── */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center space-x-2 text-xs font-semibold">
          <button
            onClick={() => {
              setFilterType('all');
              setCurrentPage(1);
            }}
            className={`px-4 py-1.5 rounded-full transition-colors cursor-pointer ${
              filterType === 'all'
                ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                : 'bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
            }`}
          >
            {t('all')} ({categories.length})
          </button>
          <button
            onClick={() => {
              setFilterType('in_use');
              setCurrentPage(1);
            }}
            className={`px-4 py-1.5 rounded-full transition-colors cursor-pointer ${
              filterType === 'in_use'
                ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                : 'bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
            }`}
          >
            {t('inUseLabel')} ({totalInUse})
          </button>
          <button
            onClick={() => {
              setFilterType('empty');
              setCurrentPage(1);
            }}
            className={`px-4 py-1.5 rounded-full transition-colors cursor-pointer ${
              filterType === 'empty'
                ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                : 'bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
            }`}
          >
            {t('emptyLabel')} ({totalEmpty})
          </button>
        </div>

        <span className="text-xs text-[#6F7E72] dark:text-[#98A89A]">
          {language === 'id'
            ? 'Kuota AI Gratis: 3 scan/hari · 1 laporan/minggu (Pro: Tanpa batas)'
            : 'Free AI Limits: 3 scans/day · 1 report/week (Pro: Unlimited)'}
        </span>
      </div>

      {/* ── FULL-WIDTH FOOD TAXONOMY TABLE CONTAINER ────────────────── */}
      <div className="bg-white dark:bg-[#181E19] rounded-[22px] border border-[#E5ECE4] dark:border-[#2A342B] shadow-2xs overflow-hidden transition-colors duration-200">
        <div className="px-6 py-4 border-b border-[#EEF3EE] dark:border-[#243025] flex items-center justify-between gap-3">
          <span className="text-sm font-bold text-[#0B1B10] dark:text-white">
            {totalEntries} {language === 'id' ? 'Kategori' : 'Categories'}
          </span>
          <button
            type="button"
            onClick={handleOpenAdd}
            className="text-xs font-bold text-[#15803D] dark:text-[#B8FF3B] hover:opacity-80 flex items-center space-x-1 cursor-pointer"
          >
            <span>+ {t('createNewCategory')}</span>
          </button>
        </div>

        {/* ── BULK ACTION BAR ───────────────────────────────────────── */}
        {selectedIds.length > 0 && (
          <div className="p-3.5 mx-4 my-3 bg-red-50/80 dark:bg-red-950/30 border border-red-200 dark:border-red-900/50 rounded-xl flex items-center justify-between flex-wrap gap-2 animate-in fade-in slide-in-from-top-1 duration-150">
            <div className="flex items-center space-x-2.5">
              <span className="w-6 h-6 rounded-full bg-red-600 text-white text-xs font-bold flex items-center justify-center">
                {selectedIds.length}
              </span>
              <span className="text-sm font-semibold text-red-900 dark:text-red-200">
                {selectedIds.length} {t('itemsSelected')}
              </span>
            </div>

            <div className="flex items-center space-x-2">
              <button
                onClick={() => setIsBulkDeleteModalOpen(true)}
                className="px-4 py-2 rounded-xl bg-red-600 hover:bg-red-700 active:scale-95 text-white text-sm font-bold flex items-center space-x-2 transition-all shadow-2xs cursor-pointer"
              >
                <Trash2 className="w-4 h-4 stroke-[2]" />
                <span>{t('deleteSelected')}</span>
              </button>
              <button
                onClick={() => setSelectedIds([])}
                className="px-3.5 py-2 rounded-xl border border-stone-300 dark:border-stone-600 hover:bg-white dark:hover:bg-[#1A241E] text-sm font-medium text-stone-700 dark:text-stone-300 transition-colors cursor-pointer"
              >
                {t('deselectAll')}
              </button>
            </div>
          </div>
        )}

        {paginatedCategories.length === 0 ? (
          <div className="py-16 text-center">
            <Folder className="w-8 h-8 text-gray-300 dark:text-gray-600 mx-auto mb-2 stroke-[1.5]" />
            <p className="text-sm font-bold text-[#111111] dark:text-[#F3F5EF]">
              No categories found
            </p>
            <p className="text-xs text-gray-500 dark:text-gray-400 mt-0.5">
              Try adjusting your search or filter.
            </p>
          </div>
        ) : (
          <div className="overflow-x-auto scrollbar-wide">
            <table className="w-full text-left border-collapse text-sm min-w-[620px]">
              <thead>
                <tr className="border-b border-[#EEF3EE] dark:border-[#243025] text-xs font-semibold text-[#6F7E72] dark:text-[#98A89A]">
                  <th className="py-3.5 px-4 w-10 text-center">
                    <button
                      onClick={toggleSelectAll}
                      aria-label="Select all rows on this page"
                      className={`w-4 h-4 rounded flex items-center justify-center transition-all cursor-pointer mx-auto ${
                        isAllPaginatedSelected
                          ? 'bg-[#16A34A] dark:bg-[#B8FF3B] text-white dark:text-[#0C2417]'
                          : isSomePaginatedSelected
                          ? 'bg-emerald-100 dark:bg-[#163220] text-[#15803D] dark:text-white'
                          : 'border border-gray-300 dark:border-gray-600 bg-white dark:bg-[#1A241E]'
                      }`}
                    >
                      {isAllPaginatedSelected ? (
                        <Check className="w-2.5 h-2.5 stroke-[3]" />
                      ) : isSomePaginatedSelected ? (
                        <Minus className="w-2.5 h-2.5 stroke-[3]" />
                      ) : null}
                    </button>
                  </th>
                  <th
                    onClick={() => handleSort('name')}
                    className="py-3.5 px-4 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
                  >
                    <div className="flex items-center space-x-1">
                      <span>{t('categoryName')}</span>
                      {sortField === 'name' ? (
                        sortOrder === 'asc' ? <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" /> : <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" />
                      ) : (
                        <ChevronsUpDown className="w-3.5 h-3.5 opacity-40 stroke-[2]" />
                      )}
                    </div>
                  </th>
                  <th
                    onClick={() => handleSort('itemCount')}
                    className="py-3.5 px-4 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
                  >
                    <div className="flex items-center space-x-1">
                      <span>{t('catalogItems')}</span>
                      {sortField === 'itemCount' ? (
                        sortOrder === 'asc' ? <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" /> : <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" />
                      ) : (
                        <ChevronsUpDown className="w-3.5 h-3.5 opacity-40 stroke-[2]" />
                      )}
                    </div>
                  </th>
                  <th className="py-3.5 px-4">
                    {language === 'id' ? 'Porsi Katalog' : 'Catalog Share'}
                  </th>
                  <th className="py-3.5 px-4">Status</th>
                  <th className="py-3.5 px-4 text-center w-24">{t('action')}</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#F0F4F0] dark:divide-[#243025]">
                {paginatedCategories.map((cat) => {
                  const isChecked = selectedIds.includes(cat.id);
                  const sharePct =
                    foods.length > 0 ? Math.round((cat.itemCount / foods.length) * 100) : 0;

                  return (
                    <tr
                      key={cat.id}
                      className={`hover:bg-[#FAFCFA] dark:hover:bg-[#19231B] transition-colors group ${
                        isChecked ? 'bg-[#EDF4ED] dark:bg-[#16291B]' : ''
                      }`}
                    >
                      <td className="py-3.5 px-4 text-center">
                        <button
                          onClick={() => toggleSelect(cat.id)}
                          aria-label={`Select ${cat.name}`}
                          className={`w-4 h-4 rounded flex items-center justify-center transition-all cursor-pointer mx-auto ${
                            isChecked
                              ? 'bg-[#16A34A] dark:bg-[#B8FF3B] text-white dark:text-[#0C2417]'
                              : 'border border-gray-300 dark:border-gray-600 bg-white dark:bg-[#1A241E]'
                          }`}
                        >
                          {isChecked && (
                            <Check className="w-2.5 h-2.5 stroke-[3]" />
                          )}
                        </button>
                      </td>

                      <td className="py-3.5 px-4 font-semibold text-sm text-[#0B1B10] dark:text-[#FAFAFA]">
                        {cat.name}
                      </td>

                      <td className="py-3.5 px-4 font-semibold text-sm text-[#0B1B10] dark:text-white tabular-nums">
                        {cat.itemCount} {language === 'id' ? 'menu' : 'foods'}
                      </td>

                      <td className="py-3.5 px-4">
                        <div className="flex items-center space-x-2.5 max-w-[160px]">
                          <div className="flex-1 h-2 rounded-full bg-[#EDF4ED] dark:bg-[#233225] overflow-hidden">
                            <div
                              className="h-full rounded-full bg-[#16A34A] dark:bg-[#4ADE80] transition-all duration-300"
                              style={{
                                width: `${Math.max(sharePct > 0 ? 8 : 0, Math.min(100, sharePct * 3))}%`,
                              }}
                            />
                          </div>
                          <span className="text-xs font-semibold tabular-nums text-[#5E6D61] dark:text-[#98A89A] w-8 text-right">
                            {sharePct}%
                          </span>
                        </div>
                      </td>

                      <td className="py-3.5 px-4">
                        {cat.itemCount > 0 ? (
                          <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-[#EBF7EA] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80]">
                            {t('inUseLabel')}
                          </span>
                        ) : (
                          <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-[#F4F7F4] dark:bg-[#202820] text-[#6F7E72] dark:text-[#98A89A]">
                            {t('emptyLabel')}
                          </span>
                        )}
                      </td>

                      <td className="py-3.5 px-4 text-center">
                        <div className="flex items-center justify-center space-x-1">
                          <button
                            onClick={() => handleEdit(cat)}
                            title={t('edit')}
                            className="w-8 h-8 rounded-lg hover:bg-[#F1F7ED] dark:hover:bg-[#163220] flex items-center justify-center text-[#5E6D61] hover:text-[#15803D] dark:hover:text-[#B8FF3B] transition-colors cursor-pointer"
                          >
                            <Pencil className="w-3.5 h-3.5 stroke-[1.8]" />
                          </button>
                          <button
                            onClick={() => handleDelete(cat)}
                            title={t('delete')}
                            className="w-8 h-8 rounded-lg hover:bg-rose-50 dark:hover:bg-rose-950/40 flex items-center justify-center text-stone-400 hover:text-rose-600 transition-colors cursor-pointer"
                          >
                            <Trash2 className="w-3.5 h-3.5 stroke-[1.8]" />
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}

        {/* ── UNIFIED PAGINATION BAR ──────────────────────────────── */}
        <Pagination
          currentPage={validCurrentPage}
          totalPages={totalPages}
          totalEntries={totalEntries}
          pageSize={pageSize}
          onPageChange={setCurrentPage}
          itemLabel={language === 'id' ? 'kategori' : 'categories'}
        />
      </div>

      {/* Category Modal */}
      <CategoryModal
        isOpen={isModalOpen}
        categoryToEdit={selectedCategory}
        onClose={() => {
          setIsModalOpen(false);
          setSelectedCategory(null);
        }}
      />

      {/* Bulk Delete Category Modal */}
      <BulkDeleteCategoryModal
        isOpen={isBulkDeleteModalOpen}
        selectedCategories={selectedCategoriesForModal}
        onClose={() => setIsBulkDeleteModalOpen(false)}
        onConfirm={handleConfirmBulkDelete}
      />
    </div>
  );
};
