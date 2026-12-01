import React, { useState, useEffect } from 'react';
import { createPortal } from 'react-dom';
import { useAdmin } from '../../context/AdminContext';
import { FoodCategory } from '../../types';
import { Folder, X, Check } from 'lucide-react';

interface CategoryModalProps {
  isOpen: boolean;
  onClose: () => void;
  categoryToEdit?: FoodCategory | null;
}

export const CategoryModal: React.FC<CategoryModalProps> = ({
  isOpen,
  onClose,
  categoryToEdit,
}) => {
  const { addCategory, updateCategory } = useAdmin();
  const [name, setName] = useState<string>('');
  const [isSubmitting, setIsSubmitting] = useState<boolean>(false);

  useEffect(() => {
    if (categoryToEdit) {
      setName(categoryToEdit.name);
    } else {
      setName('');
    }
  }, [categoryToEdit, isOpen]);

  if (!isOpen) return null;

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;

    setIsSubmitting(true);
    if (categoryToEdit) {
      await updateCategory(categoryToEdit.id, name.trim());
    } else {
      await addCategory(name.trim());
    }
    setIsSubmitting(false);
    onClose();
  };

  return createPortal(
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 sm:p-6 bg-black/50 backdrop-blur-[2px] overflow-y-auto">
      <div className="bg-white dark:bg-[#141417] w-full max-w-md rounded-2xl shadow-2xl border border-[#E4E4E7] dark:border-[#27272A] overflow-hidden flex flex-col max-h-[calc(100vh-2rem)] my-auto">
        {/* Header */}
        <div className="flex items-center justify-between px-6 py-4 border-b border-[#E4E4E7] dark:border-[#27272A] shrink-0">
          <div className="flex items-center space-x-3">
            <div className="w-9 h-9 rounded-lg bg-[#F4F4F5] dark:bg-[#1C1C20] border border-[#E4E4E7] dark:border-[#27272A] text-[#09090B] dark:text-white flex items-center justify-center">
              <Folder className="w-4 h-4 stroke-[1.8]" />
            </div>
            <div>
              <h3 className="text-base sm:text-lg font-bold text-[#09090B] dark:text-zinc-100">
                {categoryToEdit ? 'Edit Category' : 'Add New Category'}
              </h3>
              <p className="text-xs sm:text-sm text-zinc-500 dark:text-zinc-400">
                Organize verified dishes into taxonomy groups
              </p>
            </div>
          </div>
          <button
            onClick={onClose}
            className="p-1.5 rounded-lg text-zinc-400 hover:text-zinc-700 dark:hover:text-white transition-colors cursor-pointer"
          >
            <X className="w-5 h-5 stroke-[1.8]" />
          </button>
        </div>

        {/* Form */}
        <form onSubmit={handleSubmit} className="p-6 space-y-5 overflow-y-auto flex-1">
          <div>
            <label className="text-sm font-semibold text-[#09090B] dark:text-zinc-100 mb-2 block">
              Category Name *
            </label>
            <input
              type="text"
              required
              autoFocus
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="e.g. Minuman & Jus Sehat"
              className="w-full text-sm px-4 py-2.5 rounded-lg border border-[#D4D4D8] dark:border-[#27272A] bg-[#F4F4F5] dark:bg-[#1C1C20] text-[#09090B] dark:text-zinc-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-zinc-900 dark:focus-visible:ring-zinc-100 transition-colors"
            />
          </div>

          <div className="flex items-center justify-end space-x-3 pt-3 border-t border-[#E4E4E7] dark:border-[#27272A]">
            <button
              type="button"
              onClick={onClose}
              className="px-4 py-2 text-sm font-semibold text-zinc-600 dark:text-zinc-300 hover:bg-[#F4F4F5] dark:hover:bg-[#1C1C20] rounded-lg transition-colors cursor-pointer"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={isSubmitting || !name.trim()}
              className="px-5 py-2 text-sm font-semibold text-white bg-[#18181B] hover:bg-[#27272A] dark:bg-[#FAFAFA] dark:text-[#09090B] dark:hover:bg-[#E4E4E7] disabled:opacity-50 rounded-lg transition-colors flex items-center space-x-2 cursor-pointer"
            >
              <Check className="w-4 h-4 stroke-[2.2]" />
              <span>{categoryToEdit ? 'Save Changes' : 'Create Category'}</span>
            </button>
          </div>
        </form>
      </div>
    </div>,
    document.body
  );
};
