import React, { useState, useEffect } from 'react';
import { Food } from '../../types';
import { useAdmin } from '../../context/AdminContext';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';
import { X, Plus, Utensils } from 'lucide-react';

interface FoodFormModalProps {
  isOpen: boolean;
  onClose: () => void;
  foodToEdit?: Food | null;
}

export const FoodFormModal: React.FC<FoodFormModalProps> = ({
  isOpen,
  onClose,
  foodToEdit,
}) => {
  const { categories, addFood, updateFood } = useAdmin();
  const { t } = useThemeLanguage();

  const [name, setName] = useState('');
  const [category, setCategory] = useState('Lauk Protein');
  const [servingLabel, setServingLabel] = useState('1 porsi (100g)');
  const [calories, setCalories] = useState('150');
  const [protein, setProtein] = useState('10');
  const [carbs, setCarbs] = useState('15');
  const [fat, setFat] = useState('5');
  const [isSubmitting, setIsSubmitting] = useState(false);

  useEffect(() => {
    if (foodToEdit) {
      setName(foodToEdit.name);
      setCategory(foodToEdit.category || 'Lauk Protein');
      setServingLabel(foodToEdit.serving_label);
      setCalories(foodToEdit.calories.toString());
      setProtein(foodToEdit.protein_g.toString());
      setCarbs(foodToEdit.carbs_g.toString());
      setFat(foodToEdit.fat_g.toString());
    } else {
      setName('');
      setCategory(categories[0]?.name || 'Lauk Protein');
      setServingLabel('1 porsi (100g)');
      setCalories('150');
      setProtein('10');
      setCarbs('15');
      setFat('5');
    }
  }, [foodToEdit, isOpen, categories]);

  if (!isOpen) return null;

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;

    setIsSubmitting(true);
    const catObj = categories.find((c) => c.name === category);

    const foodData = {
      name: name.trim(),
      category,
      category_id: catObj?.id,
      serving_label: servingLabel.trim(),
      calories: parseInt(calories, 10) || 0,
      protein_g: parseFloat(protein) || 0,
      carbs_g: parseFloat(carbs) || 0,
      fat_g: parseFloat(fat) || 0,
      portion_grams: 100,
      source: 'admin_manual',
    };

    if (foodToEdit) {
      await updateFood(foodToEdit.id, foodData);
    } else {
      await addFood(foodData);
    }

    setIsSubmitting(false);
    onClose();
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/50 backdrop-blur-[2px]">
      <div className="bg-white dark:bg-[#141417] w-full max-w-lg rounded-2xl shadow-2xl border border-[#E4E4E7] dark:border-[#27272A] overflow-hidden">
        {/* Header */}
        <div className="flex items-center justify-between px-6 py-4 border-b border-[#E4E4E7] dark:border-[#27272A]">
          <div className="flex items-center space-x-3">
            <div className="w-9 h-9 rounded-lg bg-[#F4F4F5] dark:bg-[#1C1C20] border border-[#E4E4E7] dark:border-[#27272A] text-[#09090B] dark:text-white flex items-center justify-center">
              <Utensils className="w-4 h-4 stroke-[1.9]" />
            </div>
            <div>
              <h3 className="text-base font-bold text-[#09090B] dark:text-[#FAFAFA]">
                {foodToEdit ? t('editFoodModalTitle') : t('addFoodModalTitle')}
              </h3>
              <p className="text-xs text-[#71717A] dark:text-zinc-400">
                {t('publishDirectlySubtitle')}
              </p>
            </div>
          </div>
          <button
            onClick={onClose}
            className="w-8 h-8 rounded-lg bg-[#F4F4F5] dark:bg-[#1C1C20] text-zinc-500 hover:text-zinc-900 dark:hover:text-white flex items-center justify-center transition-colors cursor-pointer"
          >
            <X className="w-4 h-4 stroke-[2]" />
          </button>
        </div>

        {/* Form */}
        <form onSubmit={handleSubmit}>
          <div className="p-6 space-y-5 max-h-[75vh] overflow-y-auto">
            {/* Grouped Monochrome White/Gray Identity Section */}
            <div className="rounded-xl bg-[#F4F4F5] dark:bg-[#1C1C20] border border-[#E4E4E7] dark:border-[#27272A] p-4 space-y-3.5">
              <div>
                <label className="text-xs font-semibold text-[#52525B] dark:text-zinc-300 mb-1.5 block">
                  {t('foodNameField')} *
                </label>
                <input
                  type="text"
                  required
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="e.g. Ayam Bakar Madu"
                  className="w-full text-sm px-3.5 py-2.5 rounded-lg border border-[#D4D4D8] dark:border-[#27272A] bg-white dark:bg-[#141417] text-[#09090B] dark:text-white placeholder-zinc-400 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-zinc-900 dark:focus-visible:ring-zinc-100"
                />
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="text-xs font-semibold text-[#52525B] dark:text-zinc-300 mb-1.5 block">
                    {t('categoryField')}
                  </label>
                  <select
                    value={category}
                    onChange={(e) => setCategory(e.target.value)}
                    className="w-full text-sm px-3 py-2.5 rounded-lg border border-[#D4D4D8] dark:border-[#27272A] bg-white dark:bg-[#141417] text-[#09090B] dark:text-white focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-zinc-900 dark:focus-visible:ring-zinc-100 cursor-pointer"
                  >
                    {categories.map((c) => (
                      <option key={c.id} value={c.name}>
                        {c.name}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="text-xs font-semibold text-[#52525B] dark:text-zinc-300 mb-1.5 block">
                    {t('servingLabelField')} *
                  </label>
                  <input
                    type="text"
                    required
                    value={servingLabel}
                    onChange={(e) => setServingLabel(e.target.value)}
                    placeholder="e.g. 1 porsi (150g)"
                    className="w-full text-sm px-3.5 py-2.5 rounded-lg border border-[#D4D4D8] dark:border-[#27272A] bg-white dark:bg-[#141417] text-[#09090B] dark:text-white placeholder-zinc-400 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-zinc-900 dark:focus-visible:ring-zinc-100"
                  />
                </div>
              </div>
            </div>

            {/* Grouped Monochrome Nutrition Grid */}
            <div className="rounded-xl bg-[#F4F4F5] dark:bg-[#1C1C20] border border-[#E4E4E7] dark:border-[#27272A] p-4 space-y-3">
              <label className="text-xs font-semibold text-[#52525B] dark:text-zinc-300 block">
                {t('nutritionalValues')}
              </label>
              <div className="grid grid-cols-4 gap-2.5">
                <div>
                  <span className="text-[11px] font-semibold text-[#52525B] dark:text-zinc-400 block mb-1">
                    {t('caloriesKcalField')}
                  </span>
                  <input
                    type="number"
                    min="0"
                    required
                    value={calories}
                    onChange={(e) => setCalories(e.target.value)}
                    className="w-full text-sm font-bold tabular-nums text-center px-2 py-2.5 rounded-lg border border-[#D4D4D8] dark:border-[#27272A] bg-white dark:bg-[#141417] text-[#09090B] dark:text-white focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-zinc-900 dark:focus-visible:ring-zinc-100"
                  />
                </div>
                <div>
                  <span className="text-[11px] font-semibold text-[#52525B] dark:text-zinc-400 block mb-1">
                    {t('proteinLabel')} (g)
                  </span>
                  <input
                    type="number"
                    min="0"
                    step="0.1"
                    required
                    value={protein}
                    onChange={(e) => setProtein(e.target.value)}
                    className="w-full text-sm font-bold tabular-nums text-center px-2 py-2.5 rounded-lg border border-[#D4D4D8] dark:border-[#27272A] bg-white dark:bg-[#141417] text-[#09090B] dark:text-white focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-zinc-900 dark:focus-visible:ring-zinc-100"
                  />
                </div>
                <div>
                  <span className="text-[11px] font-semibold text-[#52525B] dark:text-zinc-400 block mb-1">
                    {t('carbsLabel')} (g)
                  </span>
                  <input
                    type="number"
                    min="0"
                    step="0.1"
                    required
                    value={carbs}
                    onChange={(e) => setCarbs(e.target.value)}
                    className="w-full text-sm font-bold tabular-nums text-center px-2 py-2.5 rounded-lg border border-[#D4D4D8] dark:border-[#27272A] bg-white dark:bg-[#141417] text-[#09090B] dark:text-white focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-zinc-900 dark:focus-visible:ring-zinc-100"
                  />
                </div>
                <div>
                  <span className="text-[11px] font-semibold text-[#52525B] dark:text-zinc-400 block mb-1">
                    {t('fatLabel')} (g)
                  </span>
                  <input
                    type="number"
                    min="0"
                    step="0.1"
                    required
                    value={fat}
                    onChange={(e) => setFat(e.target.value)}
                    className="w-full text-sm font-bold tabular-nums text-center px-2 py-2.5 rounded-lg border border-[#D4D4D8] dark:border-[#27272A] bg-white dark:bg-[#141417] text-[#09090B] dark:text-white focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-zinc-900 dark:focus-visible:ring-zinc-100"
                  />
                </div>
              </div>
            </div>
          </div>

          {/* Footer Actions */}
          <div className="flex items-center justify-end px-6 py-4 bg-[#FAFAFA] dark:bg-[#141417] border-t border-[#E4E4E7] dark:border-[#27272A] space-x-2.5">
            <button
              type="button"
              onClick={onClose}
              className="px-4 py-2 rounded-lg text-xs sm:text-sm font-semibold text-[#52525B] dark:text-zinc-400 hover:bg-[#F4F4F5] dark:hover:bg-[#1C1C20] transition-colors cursor-pointer"
            >
              {t('cancel')}
            </button>
            <button
              type="submit"
              disabled={isSubmitting}
              className="px-5 py-2 rounded-lg text-xs sm:text-sm font-semibold bg-[#18181B] text-white dark:bg-[#FAFAFA] dark:text-[#09090B] hover:bg-[#27272A] dark:hover:bg-[#E4E4E7] transition-colors flex items-center space-x-1.5 cursor-pointer"
            >
              <Plus className="w-4 h-4 stroke-[2.2]" />
              <span>{foodToEdit ? t('saveChanges') : t('addToCatalog')}</span>
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
