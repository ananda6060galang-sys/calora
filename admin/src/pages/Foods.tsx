import React, { useState, useMemo } from 'react';
import { useOutletContext } from 'react-router-dom';
import { useAdmin } from '../context/AdminContext';
import { useThemeLanguage } from '../context/ThemeLanguageContext';
import { AdminHeader } from '../components/layout/AdminHeader';
import { Pagination } from '../components/ui/Pagination';
import { FoodFormModal } from '../components/modals/FoodFormModal';
import { DeleteFoodConfirmModal } from '../components/modals/DeleteFoodConfirmModal';
import { Food } from '../types';
import {
  Utensils,
  Folder,
  Flame,
  Zap,
  X,
  Plus,
  ChevronUp,
  ChevronDown,
  ChevronsUpDown,
  Pencil,
  Trash2,
  Check,
  Minus,
} from 'lucide-react';

type SortField = 'name' | 'category' | 'calories' | 'created_at';
type SortOrder = 'asc' | 'desc';

export const Foods: React.FC = () => {
  const { foods, categories, deleteFood, deleteFoods, searchQuery } = useAdmin();
  const { t, language } = useThemeLanguage();
  const { handleOpenFoodModal } = useOutletContext<{
    handleOpenFoodModal: () => void;
  }>();

  const [searchTerm, setSearchTerm] = useState('');
  const [sourceTab, setSourceTab] = useState<'all' | 'barcodes'>('all');
  const [foodCategoryFilter, setFoodCategoryFilter] = useState('all');
  const [sortField, setSortField] = useState<SortField>('name');
  const [sortOrder, setSortOrder] = useState<SortOrder>('asc');

  const [currentPage, setCurrentPage] = useState(1);
  const pageSize = 10;

  const [selectedIds, setSelectedIds] = useState<string[]>([]);
  const [isEditModalOpen, setIsEditModalOpen] = useState(false);
  const [foodToEdit, setFoodToEdit] = useState<Food | null>(null);

  const [isDeleteModalOpen, setIsDeleteModalOpen] = useState(false);
  const [foodToDelete, setFoodToDelete] = useState<Food | null>(null);
  const [bulkFoodsToDelete, setBulkFoodsToDelete] = useState<Food[]>([]);

  const handleEdit = (food: Food) => {
    setFoodToEdit(food);
    setIsEditModalOpen(true);
  };

  const handleDelete = (food: Food) => {
    setFoodToDelete(food);
    setBulkFoodsToDelete([]);
    setIsDeleteModalOpen(true);
  };

  const handleDeleteBulk = () => {
    const targets = foods.filter((f) => selectedIds.includes(f.id));
    if (targets.length === 0) return;
    setFoodToDelete(null);
    setBulkFoodsToDelete(targets);
    setIsDeleteModalOpen(true);
  };

  const handleConfirmDelete = async (idOrIds: string | string[], reason: string) => {
    if (Array.isArray(idOrIds)) {
      await deleteFoods(idOrIds, reason);
      setSelectedIds((prev) => prev.filter((id) => !idOrIds.includes(id)));
    } else {
      await deleteFood(idOrIds, reason);
      setSelectedIds((prev) => prev.filter((id) => id !== idOrIds));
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

  // Metrics
  const avgCalories = useMemo(() => {
    if (foods.length === 0) return 0;
    const total = foods.reduce((acc, f) => acc + f.calories, 0);
    return Math.round(total / foods.length);
  }, [foods]);

  const highProteinDishes = useMemo(() => {
    return foods.filter((f) => f.protein_g >= 20).length;
  }, [foods]);

  const isCuratedSource = (src?: string) =>
    !src || src === 'admin_curated' || src === 'curated' || src === 'calora_curated';

  const barcodeItemsCount = useMemo(
    () => foods.filter((f) => !isCuratedSource(f.source)).length,
    [foods]
  );

  // Filtered & Sorted Foods (responds to both local searchTerm and sidebar/global searchQuery)
  const processedFoods = useMemo(() => {
    const q = (searchTerm || searchQuery).toLowerCase().trim();
    return foods
      .filter((food) => {
        const matchesSource =
          sourceTab === 'all' || !isCuratedSource(food.source);

        const matchesSearch =
          !q ||
          food.name.toLowerCase().includes(q) ||
          (food.category && food.category.toLowerCase().includes(q)) ||
          (food.source && food.source.toLowerCase().includes(q));

        const matchesCategory =
          foodCategoryFilter === 'all' ||
          food.category === foodCategoryFilter ||
          food.category_id === foodCategoryFilter;

        return matchesSource && matchesSearch && matchesCategory;
      })
      .sort((a, b) => {
        let comparison = 0;
        if (sortField === 'name') {
          comparison = a.name.localeCompare(b.name);
        } else if (sortField === 'category') {
          comparison = (a.category || '').localeCompare(b.category || '');
        } else if (sortField === 'calories') {
          comparison = (a.calories || 0) - (b.calories || 0);
        }
        return sortOrder === 'asc' ? comparison : -comparison;
      });
  }, [foods, sourceTab, searchTerm, searchQuery, foodCategoryFilter, sortField, sortOrder]);

  const totalEntries = processedFoods.length;
  const totalPages = Math.ceil(totalEntries / pageSize) || 1;
  const validCurrentPage = Math.min(Math.max(1, currentPage), totalPages);

  const paginatedFoods = useMemo(() => {
    const start = (validCurrentPage - 1) * pageSize;
    return processedFoods.slice(start, start + pageSize);
  }, [processedFoods, validCurrentPage, pageSize]);

  const paginatedIds = useMemo(() => paginatedFoods.map((f) => f.id), [paginatedFoods]);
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

  return (
    <div className="space-y-6 pb-12">
      {/* ── HEADER WITH TOP SEARCH BAR ─────────────────────────────── */}
      <AdminHeader
        title={language === 'id' ? 'Makanan & Barcode' : 'Foods & Barcodes'}
        actionLabel={language === 'id' ? 'Tambah Makanan' : 'Add Food / Barcode'}
        onAction={handleOpenFoodModal}
        actionIcon={Plus}
        showSearch={true}
        searchValue={searchTerm}
        onSearchChange={(val) => {
          setSearchTerm(val);
          setCurrentPage(1);
        }}
        searchPlaceholder={
          language === 'id'
            ? 'Cari makanan, barcode, kategori...'
            : 'Search foods, barcodes, categories...'
        }
      />

      {/* ── 4-CARD CALORA PAGE 1 KPI STRIP ─────────────────────────── */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-5">
        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Total Makanan' : 'Total Foods'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {foods.length.toLocaleString()}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#0B1B10] text-[#4ADE80] dark:bg-[#B8FF3B] dark:text-[#0C2417] flex items-center justify-center shrink-0">
            <Utensils className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Total Kategori' : 'Categories'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {categories.length}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#F4F7F4] dark:bg-[#202820] text-[#3F4E43] dark:text-[#D4E2D5] flex items-center justify-center shrink-0">
            <Folder className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Rata-rata Kalori' : 'Avg Calories'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {avgCalories}{' '}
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
              {language === 'id' ? 'Tinggi Protein (>=20g)' : 'High Protein (>=20g)'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {highProteinDishes}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#EBF7EA] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] flex items-center justify-center shrink-0">
            <Zap className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>
      </div>

      {/* ── TOOLBAR: CATEGORY PILLS + SOURCE TOGGLE ────────────────── */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center flex-wrap gap-2">
          <button
            onClick={() => {
              setFoodCategoryFilter('all');
              setCurrentPage(1);
            }}
            className={`px-3.5 py-1.5 rounded-full text-xs font-semibold transition-colors whitespace-nowrap cursor-pointer ${
              foodCategoryFilter === 'all'
                ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                : 'bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
            }`}
          >
            {language === 'id' ? 'Semua Kategori' : 'All Categories'}
          </button>
          {categories.map((c) => (
            <button
              key={c.id}
              onClick={() => {
                setFoodCategoryFilter(c.name);
                setCurrentPage(1);
              }}
              className={`px-3.5 py-1.5 rounded-full text-xs font-semibold transition-colors whitespace-nowrap cursor-pointer ${
                foodCategoryFilter === c.name
                  ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                  : 'bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
              }`}
            >
              {c.name}
            </button>
          ))}
        </div>

        <div className="flex items-center gap-2">
          <div className="inline-flex items-center p-1 rounded-full bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] shrink-0">
            <button
              type="button"
              onClick={() => {
                setSourceTab('all');
                setCurrentPage(1);
              }}
              className={`px-3 py-1 rounded-full text-xs font-semibold transition-colors cursor-pointer ${
                sourceTab === 'all'
                  ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                  : 'text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
              }`}
            >
              {language === 'id' ? 'Semua' : 'All'} ({foods.length})
            </button>
            <button
              type="button"
              onClick={() => {
                setSourceTab('barcodes');
                setCurrentPage(1);
              }}
              className={`px-3 py-1 rounded-full text-xs font-semibold transition-colors cursor-pointer ${
                sourceTab === 'barcodes'
                  ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                  : 'text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
              }`}
            >
              Barcodes ({barcodeItemsCount})
            </button>
          </div>

          {(searchTerm || sourceTab !== 'all' || foodCategoryFilter !== 'all') && (
            <button
              onClick={() => {
                setSearchTerm('');
                setSourceTab('all');
                setFoodCategoryFilter('all');
                setCurrentPage(1);
              }}
              className="text-xs font-semibold text-[#15803D] dark:text-[#B8FF3B] hover:underline shrink-0 cursor-pointer flex items-center space-x-1 px-2"
            >
              <X className="w-3.5 h-3.5" />
              <span>Reset</span>
            </button>
          )}
        </div>
      </div>

      {/* ── FOODS TABLE ─────────────────────────────────────────────── */}
      <div className="bg-white dark:bg-[#181E19] rounded-[22px] border border-[#E5ECE4] dark:border-[#2A342B] shadow-2xs overflow-hidden transition-colors duration-200">
        <div className="px-6 py-4 border-b border-[#EEF3EE] dark:border-[#243025] flex items-center justify-between gap-3">
          <span className="text-sm font-bold text-[#0B1B10] dark:text-white">
            {totalEntries} {language === 'id' ? 'menu' : 'items'}
          </span>
          <button
            type="button"
            onClick={handleOpenFoodModal}
            className="text-xs font-bold text-[#15803D] dark:text-[#B8FF3B] hover:opacity-80 flex items-center space-x-1 cursor-pointer"
          >
            <Plus className="w-3.5 h-3.5 stroke-[2.5]" />
            <span>{language === 'id' ? 'Tambah Makanan' : 'Add Food'}</span>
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
                onClick={handleDeleteBulk}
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

        {paginatedFoods.length === 0 ? (
          <div className="py-16 text-center">
            <Utensils className="w-8 h-8 text-gray-300 dark:text-gray-600 mx-auto mb-2 stroke-[1.5]" />
            <p className="text-sm font-bold text-[#111111] dark:text-[#F3F5EF]">
              {t('noFoodsFound')}
            </p>
            <p className="text-xs text-gray-500 dark:text-gray-400 mt-0.5">
              {t('noFoodsFilterHelp')}
            </p>
          </div>
        ) : (
          <div className="overflow-x-auto scrollbar-wide">
            <table className="w-full text-left border-collapse text-sm min-w-[760px]">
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
                      <span>{language === 'id' ? 'Nama Makanan' : 'Food Name'}</span>
                      {sortField === 'name' ? (
                        sortOrder === 'asc' ? <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" /> : <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" />
                      ) : (
                        <ChevronsUpDown className="w-3.5 h-3.5 opacity-40 stroke-[2]" />
                      )}
                    </div>
                  </th>
                  <th
                    onClick={() => handleSort('category')}
                    className="py-3.5 px-4 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
                  >
                    <div className="flex items-center space-x-1">
                      <span>{language === 'id' ? 'Kategori' : 'Category'}</span>
                      {sortField === 'category' ? (
                        sortOrder === 'asc' ? <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" /> : <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" />
                      ) : (
                        <ChevronsUpDown className="w-3.5 h-3.5 opacity-40 stroke-[2]" />
                      )}
                    </div>
                  </th>
                  <th
                    onClick={() => handleSort('calories')}
                    className="py-3.5 px-4 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
                  >
                    <div className="flex items-center space-x-1">
                      <span>{language === 'id' ? 'Kalori' : 'Calories'}</span>
                      {sortField === 'calories' ? (
                        sortOrder === 'asc' ? <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" /> : <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" />
                      ) : (
                        <ChevronsUpDown className="w-3.5 h-3.5 opacity-40 stroke-[2]" />
                      )}
                    </div>
                  </th>
                  <th className="py-3.5 px-4">Protein</th>
                  <th className="py-3.5 px-4">{language === 'id' ? 'Karbohidrat' : 'Carbs'}</th>
                  <th className="py-3.5 px-4">{language === 'id' ? 'Lemak' : 'Fat'}</th>
                  <th className="py-3.5 px-4">{language === 'id' ? 'Label Porsi' : 'Serving'}</th>
                  <th className="py-3.5 px-4 text-center w-24">{t('action')}</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#F0F4F0] dark:divide-[#243025]">
                {paginatedFoods.map((food) => {
                  const isChecked = selectedIds.includes(food.id);
                  return (
                    <tr
                      key={food.id}
                      className={`hover:bg-[#FAFCFA] dark:hover:bg-[#19231B] transition-colors group ${
                        isChecked ? 'bg-[#EDF4ED] dark:bg-[#16291B]' : ''
                      }`}
                    >
                      <td className="py-3.5 px-4 text-center">
                        <button
                          onClick={() => toggleSelect(food.id)}
                          aria-label={`Select ${food.name}`}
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
                        {food.name}
                      </td>

                      <td className="py-3.5 px-4 text-sm text-[#5E6D61] dark:text-stone-300 font-medium">
                        {food.category || 'General'}
                      </td>

                      <td className="py-3.5 px-4 text-sm font-bold tabular-nums text-[#0B1B10] dark:text-white">
                        {food.calories} kcal
                      </td>

                      <td className="py-3.5 px-4 text-xs sm:text-sm font-medium tabular-nums text-[#5E6D61] dark:text-stone-300">
                        {food.protein_g}g
                      </td>

                      <td className="py-3.5 px-4 text-xs sm:text-sm font-medium tabular-nums text-[#5E6D61] dark:text-stone-300">
                        {food.carbs_g}g
                      </td>

                      <td className="py-3.5 px-4 text-xs sm:text-sm font-medium tabular-nums text-[#5E6D61] dark:text-stone-300">
                        {food.fat_g}g
                      </td>

                      <td className="py-3.5 px-4 text-xs sm:text-[13px] text-[#6F7E72] dark:text-stone-400">
                        {food.serving_label || '100g'}
                      </td>

                      <td className="py-3.5 px-4 text-center">
                        <div className="flex items-center justify-center space-x-1">
                          <button
                            onClick={() => handleEdit(food)}
                            title={t('edit')}
                            className="w-8 h-8 rounded-lg hover:bg-[#F1F7ED] dark:hover:bg-[#163220] flex items-center justify-center text-[#5E6D61] hover:text-[#15803D] dark:hover:text-[#B8FF3B] transition-colors cursor-pointer"
                          >
                            <Pencil className="w-3.5 h-3.5 stroke-[1.8]" />
                          </button>
                          <button
                            onClick={() => handleDelete(food)}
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
          itemLabel={t('entriesText')}
        />
      </div>

      {/* Edit Food Modal */}
      <FoodFormModal
        isOpen={isEditModalOpen}
        foodToEdit={foodToEdit}
        onClose={() => {
          setIsEditModalOpen(false);
          setFoodToEdit(null);
        }}
      />

      {/* Delete Food Modal with Reason (Single or Bulk) */}
      <DeleteFoodConfirmModal
        isOpen={isDeleteModalOpen}
        food={foodToDelete}
        foods={bulkFoodsToDelete}
        onClose={() => {
          setIsDeleteModalOpen(false);
          setFoodToDelete(null);
          setBulkFoodsToDelete([]);
        }}
        onConfirm={handleConfirmDelete}
      />
    </div>
  );
};
