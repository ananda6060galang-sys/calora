import React from 'react';
import { useOutletContext } from 'react-router-dom';
import { AdminHeader } from '../components/layout/AdminHeader';
import { DashboardStatCards } from '../components/dashboard/DashboardStatCards';
import { FoodRequestActivityChart } from '../components/dashboard/FoodRequestActivityChart';
import { SecondaryMetricsCard } from '../components/dashboard/SecondaryMetricsCard';
import { PublicFoodDatabaseTable } from '../components/dashboard/PublicFoodDatabaseTable';
import { useThemeLanguage } from '../context/ThemeLanguageContext';
import { FoodRequest, Food } from '../types';

interface OutletContextType {
  handleOpenRequestModal: (req: FoodRequest) => void;
  handleOpenFoodModal: () => void;
  handleEditFood?: (food: Food) => void;
}

export const Dashboard: React.FC = () => {
  const { handleOpenRequestModal, handleOpenFoodModal, handleEditFood } =
    useOutletContext<OutletContextType>();
  const { t, language } = useThemeLanguage();

  return (
    <div className="w-full pb-6">
      {/* ── ROW 0: TOP HEADER BAR ─────────────────────────────────── */}
      <AdminHeader
        title={t('dashboard') || (language === 'id' ? 'Dasbor' : 'Dashboard')}
        actionLabel={
          language === 'id' ? 'Tambah Makanan' : 'Add Food Item'
        }
        onAction={handleOpenFoodModal}
        searchPlaceholder={
          language === 'id'
            ? 'Cari makanan, kategori, pengguna...'
            : 'Search foods, categories, users...'
        }
      />

      {/* ── ROW 1: 3 OBSIDIAN-EMERALD SPOTLIGHT KPI CARDS ─────────── */}
      <DashboardStatCards />

      {/* ── ROW 2: 8 COLS (Activity Chart) + 4 COLS (Requests Sage Card) ── */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-6 items-stretch mb-6">
        <div className="xl:col-span-8 flex flex-col">
          <FoodRequestActivityChart />
        </div>

        <div className="xl:col-span-4 flex flex-col">
          <SecondaryMetricsCard />
        </div>
      </div>

      {/* ── ROW 3: FULL-WIDTH RECENT FOODS & QUEUE TABLE ─────────── */}
      <PublicFoodDatabaseTable
        onEditFood={handleEditFood}
        onOpenRequestModal={handleOpenRequestModal}
      />
    </div>
  );
};
