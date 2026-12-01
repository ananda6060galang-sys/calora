import React, { useState } from 'react';
import { useAdmin } from '../context/AdminContext';
import { useThemeLanguage } from '../context/ThemeLanguageContext';
import { AdminHeader } from '../components/layout/AdminHeader';
import { supabase } from '../lib/supabase';
import {
  ShieldCheck,
  Database,
  CheckCircle2,
  RotateCw,
  LogOut,
  Globe,
  SunMedium,
} from 'lucide-react';

export const Settings: React.FC = () => {
  const { user, logout, foods, categories, requests, users } = useAdmin();
  const { t, language, setLanguage, isDark, toggleTheme } = useThemeLanguage();
  const [isTesting, setIsTesting] = useState(false);
  const [dbStatus, setDbStatus] = useState<string | null>(null);
  const [searchFilter, setSearchFilter] = useState('');

  const testSupabaseConnection = async () => {
    setIsTesting(true);
    setDbStatus(null);
    try {
      const { error } = await supabase.from('food_categories').select('count');
      if (error) {
        setDbStatus(`Supabase responded with: ${error.message}`);
      } else {
        setDbStatus('Successfully connected to Supabase PostgreSQL cluster.');
      }
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Connection failed';
      setDbStatus(`Connection check: ${message}`);
    } finally {
      setIsTesting(false);
    }
  };

  return (
    <div className="space-y-6 animate-fade-in font-sans pb-12">
      {/* ── HEADER WITH TOP SEARCH + TEST SUPABASE CTA ─────────────── */}
      <AdminHeader
        title={language === 'id' ? 'Pengaturan' : 'Settings'}
        actionLabel={isTesting ? 'Testing...' : 'Test Supabase'}
        actionIcon={RotateCw}
        onAction={testSupabaseConnection}
        showSearch={true}
        searchValue={searchFilter}
        onSearchChange={setSearchFilter}
        searchPlaceholder={
          language === 'id'
            ? 'Cari pengaturan atau tabel RLS...'
            : 'Search settings or RLS tables...'
        }
      />

      {/* ── 1. ACTIVE ADMINISTRATOR PROFILE CARD (Matching Page 1) ── */}
      <div className="p-6 bg-white dark:bg-[#181E19] rounded-[22px] border border-[#E5ECE4] dark:border-[#2A342B] shadow-2xs space-y-5">
        <div className="flex items-center space-x-3.5">
          <div className="relative w-12 h-12 rounded-full bg-[#0B1B10] flex items-center justify-center text-[#B8FF3B] overflow-hidden shrink-0">
            {user?.avatar_url ? (
              <img
                src={user.avatar_url}
                alt={user.name || 'Admin'}
                className="w-full h-full object-cover rounded-full absolute inset-0"
                onError={(e) => {
                  (e.currentTarget as HTMLElement).style.display = 'none';
                }}
              />
            ) : null}
            <ShieldCheck className="w-6 h-6 stroke-[1.8]" />
          </div>
          <div>
            <h3 className="text-base font-bold text-[#0B1B10] dark:text-white">
              Active Administrator Profile
            </h3>
            <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] mt-0.5">
              Role permissions verified by PostgreSQL Row Level Security (RLS)
            </p>
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-4 border-t border-[#EEF3EE] dark:border-[#243025]">
          <div>
            <span className="text-xs text-[#6F7E72] dark:text-[#98A89A] block">
              Account Name
            </span>
            <span className="text-sm font-bold text-[#0B1B10] dark:text-white mt-0.5 block">
              {user?.name || 'Calora Admin'}
            </span>
          </div>
          <div>
            <span className="text-xs text-[#6F7E72] dark:text-[#98A89A] block">
              Email Address
            </span>
            <span className="text-sm font-bold text-[#0B1B10] dark:text-white mt-0.5 block">
              {user?.email || 'admin@calora.app'}
            </span>
          </div>
          <div>
            <span className="text-xs text-[#6F7E72] dark:text-[#98A89A] block">
              Console Role
            </span>
            <span className="inline-block mt-1 px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-[#0B1B10] text-[#4ADE80] dark:bg-[#B8FF3B] dark:text-[#0C2417]">
              Super Admin
            </span>
          </div>
          <div>
            <span className="text-xs text-[#6F7E72] dark:text-[#98A89A] block">
              Security Status
            </span>
            <span className="inline-flex items-center text-[#15803D] dark:text-[#4ADE80] font-semibold space-x-1.5 text-xs mt-1">
              <CheckCircle2 className="w-4 h-4 stroke-[2]" />
              <span>Full CRUD Access</span>
            </span>
          </div>
        </div>

        <div className="pt-2 flex justify-end border-t border-[#EEF3EE] dark:border-[#243025]">
          <button
            type="button"
            onClick={() => logout()}
            className="px-4 py-2 rounded-full text-xs sm:text-sm font-semibold border border-rose-200 dark:border-rose-900/60 text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30 flex items-center space-x-1.5 transition-colors cursor-pointer"
          >
            <LogOut className="w-4 h-4 stroke-[1.8]" />
            <span>{t('logout')}</span>
          </button>
        </div>
      </div>

      {/* ── 2. SUPABASE POSTGRESQL BACKEND BAR (Matching Page 1) ────── */}
      <div className="p-6 bg-white dark:bg-[#181E19] rounded-[22px] border border-[#E5ECE4] dark:border-[#2A342B] shadow-2xs space-y-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="flex items-center space-x-3.5">
            <div className="w-11 h-11 rounded-full bg-[#F1F7ED] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] flex items-center justify-center shrink-0">
              <Database className="w-5 h-5 stroke-[1.9]" />
            </div>
            <div>
              <h3 className="text-base font-bold text-[#0B1B10] dark:text-white">
                Supabase PostgreSQL Backend
              </h3>
              <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] mt-0.5">
                {foods.length} foods · {categories.length} categories · {requests.length} requests · {users.length} accounts · RLS protected
              </p>
            </div>
          </div>

          <button
            type="button"
            onClick={testSupabaseConnection}
            disabled={isTesting}
            className="px-4 py-2.5 rounded-[10px] bg-white dark:bg-[#202820] hover:bg-[#0B1B10] hover:border-[#0B1B10] hover:text-white dark:hover:bg-[#B8FF3B] dark:hover:text-[#0C2417] border border-[#DCE5DD] dark:border-[#2D382D] text-[#0B1B10] dark:text-white text-xs sm:text-sm font-semibold flex items-center justify-center space-x-2 cursor-pointer transition-colors shrink-0"
          >
            <RotateCw className={`w-4 h-4 ${isTesting ? 'animate-spin' : ''}`} />
            <span>{isTesting ? 'Testing...' : 'Test Connection'}</span>
          </button>
        </div>

        {dbStatus && (
          <div
            className={`p-3 rounded-xl text-xs font-medium border ${
              dbStatus.includes('Successfully')
                ? 'bg-[#F1F7ED] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] border-[#CDE6CE] dark:border-[#24472D]'
                : 'bg-amber-50 dark:bg-amber-950/40 text-amber-800 dark:text-amber-300 border-amber-200 dark:border-amber-800'
            }`}
          >
            {dbStatus}
          </div>
        )}
      </div>

      {/* ── 3. LANGUAGE & APPEARANCE PREFERENCES (CALM WHITE CARDS) ── */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="p-6 bg-white dark:bg-[#181E19] rounded-[22px] border border-[#E5ECE4] dark:border-[#2A342B] space-y-4 shadow-2xs">
          <div className="flex items-start justify-between">
            <div>
              <h3 className="text-base font-bold text-[#0B1B10] dark:text-white">
                {language === 'id' ? 'Bahasa & Lokalisasi' : 'Language & Localization'}
              </h3>
              <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] mt-0.5">
                Syncs admin labels &amp; EN | ID switcher
              </p>
            </div>
            <Globe className="w-5 h-5 text-[#15803D] dark:text-[#B8FF3B]" />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <button
              type="button"
              onClick={() => setLanguage('en')}
              className={`p-4 rounded-2xl text-left transition-colors cursor-pointer border ${
                language === 'en'
                  ? 'bg-[#F1F7ED] dark:bg-[#163220] border-[#16A34A] dark:border-[#B8FF3B] text-[#0B1B10] dark:text-white'
                  : 'bg-[#FAFBF9] dark:bg-[#202820] text-[#0B1B10] dark:text-[#E2EAE3] border-[#E5ECE4] dark:border-[#2D382D]'
              }`}
            >
              <span
                className={`inline-block px-2 py-0.5 rounded-full text-[10px] font-bold mb-2 ${
                  language === 'en'
                    ? 'bg-[#0B1B10] text-[#4ADE80] dark:bg-[#B8FF3B] dark:text-[#0C2417]'
                    : 'bg-white dark:bg-[#181E19] text-[#6F7E72] dark:text-[#98A89A]'
                }`}
              >
                {language === 'en' ? 'ACTIVE' : 'SELECT'}
              </span>
              <span className="text-sm font-bold block">English (EN)</span>
              <span className="text-xs text-[#6F7E72] dark:text-[#98A89A] block mt-0.5">
                Default admin copy
              </span>
            </button>

            <button
              type="button"
              onClick={() => setLanguage('id')}
              className={`p-4 rounded-2xl text-left transition-colors cursor-pointer border ${
                language === 'id'
                  ? 'bg-[#F1F7ED] dark:bg-[#163220] border-[#16A34A] dark:border-[#B8FF3B] text-[#0B1B10] dark:text-white'
                  : 'bg-[#FAFBF9] dark:bg-[#202820] text-[#0B1B10] dark:text-[#E2EAE3] border-[#E5ECE4] dark:border-[#2D382D]'
              }`}
            >
              <span
                className={`inline-block px-2 py-0.5 rounded-full text-[10px] font-bold mb-2 ${
                  language === 'id'
                    ? 'bg-[#0B1B10] text-[#4ADE80] dark:bg-[#B8FF3B] dark:text-[#0C2417]'
                    : 'bg-white dark:bg-[#181E19] text-[#6F7E72] dark:text-[#98A89A]'
                }`}
              >
                {language === 'id' ? 'AKTIF' : 'SELECT'}
              </span>
              <span className="text-sm font-bold block">Bahasa Indonesia (ID)</span>
              <span className="text-xs text-[#6F7E72] dark:text-[#98A89A] block mt-0.5">
                Switch via header pill
              </span>
            </button>
          </div>
        </div>

        <div className="p-6 bg-white dark:bg-[#181E19] rounded-[22px] border border-[#E5ECE4] dark:border-[#2A342B] space-y-4 shadow-2xs">
          <div className="flex items-start justify-between">
            <div>
              <h3 className="text-base font-bold text-[#0B1B10] dark:text-white">
                {language === 'id' ? 'Tampilan & Tema' : 'Appearance & Theme'}
              </h3>
              <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] mt-0.5">
                Calora Light &amp; Obsidian Dark surfaces
              </p>
            </div>
            <SunMedium className="w-5 h-5 text-[#15803D] dark:text-[#B8FF3B]" />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <button
              type="button"
              onClick={() => isDark && toggleTheme()}
              className={`p-4 rounded-2xl text-left transition-colors cursor-pointer border ${
                !isDark
                  ? 'bg-[#F1F7ED] border-[#16A34A] text-[#0B1B10]'
                  : 'bg-[#FAFBF9] dark:bg-[#202820] border-[#E5ECE4] dark:border-[#2D382D] text-[#0B1B10] dark:text-[#E2EAE3]'
              }`}
            >
              <span
                className={`inline-block px-2 py-0.5 rounded-full text-[10px] font-bold mb-2 ${
                  !isDark ? 'bg-[#0B1B10] text-[#4ADE80]' : 'bg-white dark:bg-[#181E19] text-[#6F7E72] dark:text-[#98A89A]'
                }`}
              >
                {!isDark ? 'ACTIVE' : 'LIGHT'}
              </span>
              <span className="text-sm font-bold block">Light Paper</span>
              <span className="text-xs text-[#6F7E72] dark:text-[#98A89A] block mt-0.5">
                Clean white Calora workspace
              </span>
            </button>

            <button
              type="button"
              onClick={() => !isDark && toggleTheme()}
              className={`p-4 rounded-2xl text-left transition-colors cursor-pointer border ${
                isDark
                  ? 'bg-[#163220] border-[#B8FF3B] text-white'
                  : 'bg-[#FAFBF9] border-[#E5ECE4] text-[#0B1B10]'
              }`}
            >
              <span
                className={`inline-block px-2 py-0.5 rounded-full text-[10px] font-bold mb-2 ${
                  isDark ? 'bg-[#B8FF3B] text-[#0C2417]' : 'bg-white text-[#6F7E72]'
                }`}
              >
                {isDark ? 'ACTIVE' : 'DARK'}
              </span>
              <span className="text-sm font-bold block">Obsidian Dark</span>
              <span className="text-xs text-[#6F7E72] dark:text-[#A3C2A8] block mt-0.5">
                Low-glare dark mode
              </span>
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};
