import React, { useState, useMemo } from 'react';
import { useAdmin } from '../context/AdminContext';
import { useThemeLanguage } from '../context/ThemeLanguageContext';
import { AdminHeader } from '../components/layout/AdminHeader';
import { Pagination } from '../components/ui/Pagination';
import {
  Users,
  ShieldCheck,
  CheckCircle2,
  Download,
  ChevronUp,
  ChevronDown,
  ChevronsUpDown,
  Check,
  Minus,
  Ban,
} from 'lucide-react';
import { Profile } from '../types';

type SortField = 'name' | 'role' | 'submissions' | 'created_at';
type SortOrder = 'asc' | 'desc';

export const UsersPage: React.FC = () => {
  const { users, requests, toggleBlockUser, searchQuery } = useAdmin();
  const { t, language } = useThemeLanguage();

  const [localSearch, setLocalSearch] = useState('');
  const [directoryTab, setDirectoryTab] = useState<'all' | 'active' | 'admin' | 'pro' | 'blocked'>('all');
  const [sortField, setSortField] = useState<SortField>('created_at');
  const [sortOrder, setSortOrder] = useState<SortOrder>('desc');
  const [currentPage, setCurrentPage] = useState(1);
  const pageSize = 10;
  const [selectedIds, setSelectedIds] = useState<string[]>([]);

  // State for block/unblock confirmation modal
  const [targetUserForBlock, setTargetUserForBlock] = useState<{
    user: Profile;
    action: 'block' | 'unblock';
  } | null>(null);
  const [isActionSubmitting, setIsActionSubmitting] = useState(false);

  // Submissions count mapping per user
  const userSubmissionCounts = useMemo(() => {
    const counts: Record<string, number> = {};
    requests.forEach((r) => {
      counts[r.user_id] = (counts[r.user_id] || 0) + 1;
    });
    return counts;
  }, [requests]);

  // Filtering
  const filteredUsers = useMemo(() => {
    const q = (localSearch || searchQuery).toLowerCase().trim();
    return users.filter((u) => {
      const matchTab =
        directoryTab === 'all' ||
        (directoryTab === 'active' && !u.is_blocked) ||
        (directoryTab === 'admin' && u.role === 'admin') ||
        (directoryTab === 'pro' && !!u.is_premium) ||
        (directoryTab === 'blocked' && !!u.is_blocked);
      const matchSearch =
        !q ||
        u.name.toLowerCase().includes(q) ||
        (u.email && u.email.toLowerCase().includes(q));
      return matchTab && matchSearch;
    });
  }, [users, directoryTab, localSearch, searchQuery]);

  // Sorting
  const sortedUsers = useMemo(() => {
    return [...filteredUsers].sort((a, b) => {
      let comparison = 0;
      if (sortField === 'name') {
        comparison = a.name.localeCompare(b.name);
      } else if (sortField === 'role') {
        comparison = a.role.localeCompare(b.role);
      } else if (sortField === 'submissions') {
        const countA = userSubmissionCounts[a.id] || 0;
        const countB = userSubmissionCounts[b.id] || 0;
        comparison = countA - countB;
      } else if (sortField === 'created_at') {
        const dateA = a.created_at ? new Date(a.created_at).getTime() : 0;
        const dateB = b.created_at ? new Date(b.created_at).getTime() : 0;
        comparison = dateA - dateB;
      }
      return sortOrder === 'asc' ? comparison : -comparison;
    });
  }, [filteredUsers, sortField, sortOrder, userSubmissionCounts]);

  const totalEntries = sortedUsers.length;
  const totalPages = Math.max(1, Math.ceil(totalEntries / pageSize));
  const validCurrentPage = Math.min(currentPage, totalPages);

  const paginatedUsers = useMemo(() => {
    const startIndex = (validCurrentPage - 1) * pageSize;
    return sortedUsers.slice(startIndex, startIndex + pageSize);
  }, [sortedUsers, validCurrentPage, pageSize]);

  const paginatedIds = useMemo(() => paginatedUsers.map((u) => u.id), [paginatedUsers]);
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

  const handleSort = (field: SortField) => {
    if (sortField === field) {
      setSortOrder(sortOrder === 'asc' ? 'desc' : 'asc');
    } else {
      setSortField(field);
      setSortOrder('asc');
    }
  };

  const totalAdmins = users.filter((u) => u.role === 'admin').length;
  const totalActive = users.filter((u) => !u.is_blocked).length;
  const totalBlocked = users.filter((u) => !!u.is_blocked).length;
  const totalPro = users.filter((u) => !!u.is_premium).length;

  const handleExecuteBlockAction = async () => {
    if (!targetUserForBlock) return;
    try {
      setIsActionSubmitting(true);
      await toggleBlockUser(targetUserForBlock.user.id, targetUserForBlock.action === 'block');
      setTargetUserForBlock(null);
    } catch (err) {
      console.error('Failed to execute block action:', err);
    } finally {
      setIsActionSubmitting(false);
    }
  };

  const handleExportDirectory = () => {
    const headers = ['Name', 'Email', 'Role', 'Plan Tier', 'Status', 'Submissions'];
    const rows = sortedUsers.map((u) => [
      `"${(u.name || '').replace(/"/g, '""')}"`,
      `"${(u.email || '').replace(/"/g, '""')}"`,
      u.role,
      u.is_premium ? 'Calora Pro' : 'Free Tier',
      u.is_blocked ? 'blocked' : 'active',
      String(userSubmissionCounts[u.id] || 0),
    ]);
    const csv = [headers.join(','), ...rows.map((r) => r.join(','))].join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `calora-users-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div className="space-y-6 animate-fade-in font-sans pb-12">
      {/* ── HEADER WITH SEARCH + EXPORT DIRECTORY ──────────────────── */}
      <AdminHeader
        title={language === 'id' ? 'Pengguna & Pro' : 'Users & Pro'}
        actionLabel={language === 'id' ? 'Ekspor Direktori' : 'Export Directory'}
        actionIcon={Download}
        onAction={handleExportDirectory}
        showSearch={true}
        searchValue={localSearch}
        onSearchChange={(val) => {
          setLocalSearch(val);
          setCurrentPage(1);
        }}
        searchPlaceholder={
          language === 'id'
            ? 'Cari nama, email, atau paket Pro...'
            : 'Search name, email, or Pro tier...'
        }
      />

      {/* ── 4-CARD CALORA PAGE 1 KPI STRIP ─────────────────────────── */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-5">
        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Total Pengguna' : 'Registered Users'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {users.length.toLocaleString()}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#0B1B10] text-[#4ADE80] dark:bg-[#B8FF3B] dark:text-[#0C2417] flex items-center justify-center shrink-0">
            <Users className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              Administrator
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {totalAdmins}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#F4F7F4] dark:bg-[#202820] text-[#3F4E43] dark:text-[#D4E2D5] flex items-center justify-center shrink-0">
            <ShieldCheck className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {t('active')}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {totalActive}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#EBF7EA] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] flex items-center justify-center shrink-0">
            <CheckCircle2 className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              Calora Pro
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {totalPro}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#F1F7ED] dark:bg-[#163220] text-[#15803D] dark:text-[#B8FF3B] flex items-center justify-center shrink-0">
            <CheckCircle2 className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>
      </div>

      {/* ── USERS TABLE CONTAINER ───────────────────────────────────── */}
      <div className="bg-white dark:bg-[#181E19] rounded-[22px] border border-[#E5ECE4] dark:border-[#2A342B] shadow-2xs overflow-hidden transition-colors duration-200">
        {/* TOOLBAR */}
        <div className="px-6 py-5 border-b border-[#EAECE8] dark:border-[#212E23] flex flex-col md:flex-row md:items-center justify-between gap-3 text-sm">
          <div>
            <h3 className="font-bold text-base text-[#0B1B10] dark:text-[#F3F5EF]">
              {language === 'id' ? 'Direktori Pengguna & Akses Pro' : 'User Directory & Pro Access'}
            </h3>
            <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] mt-0.5">
              {totalEntries}{' '}
              {language === 'id'
                ? 'profil Supabase & status is_premium'
                : 'Supabase profiles & is_premium entitlement overview'}
            </p>
          </div>

          <div className="flex items-center flex-wrap gap-2.5">
            <div className="inline-flex items-center space-x-1 p-1 bg-[#F4F7F4] dark:bg-[#202820] rounded-[12px] border border-[#DCE5DD] dark:border-[#2D382D] text-xs font-semibold overflow-x-auto">
              {[
                { key: 'all' as const, label: `${t('all')} (${users.length})` },
                { key: 'active' as const, label: `${t('active')} (${totalActive})` },
                { key: 'admin' as const, label: `Admin (${totalAdmins})` },
                { key: 'pro' as const, label: `Pro Tier (${totalPro})` },
                ...(totalBlocked > 0
                  ? [{ key: 'blocked' as const, label: `${t('blocked')} (${totalBlocked})` }]
                  : []),
              ].map((tab) => (
                <button
                  key={tab.key}
                  onClick={() => {
                    setDirectoryTab(tab.key);
                    setCurrentPage(1);
                  }}
                  className={`px-3 py-1.5 rounded-[9px] transition-colors whitespace-nowrap cursor-pointer ${
                    directoryTab === tab.key
                      ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                      : 'text-[#5E6D61] hover:text-[#0B1B10] dark:text-[#98A89A] dark:hover:text-white'
                  }`}
                >
                  {tab.label}
                </button>
              ))}
            </div>
          </div>
        </div>

        {/* ── SELECTION BAR ─────────────────────────────────────────── */}
        {selectedIds.length > 0 && (
          <div className="p-3.5 mx-4 my-3 bg-[#EDF4ED] dark:bg-[#152B1E] border border-[#CDE6CE] dark:border-[#24472D] rounded-xl flex items-center justify-between flex-wrap gap-2 animate-row-in">
            <div className="flex items-center space-x-2.5">
              <span className="w-6 h-6 rounded-full bg-[#0B1B10] dark:bg-[#B8FF3B] text-white dark:text-[#0C2417] text-xs font-bold flex items-center justify-center">
                {selectedIds.length}
              </span>
              <span className="text-sm font-semibold text-[#0B1B10] dark:text-white">
                {selectedIds.length} {t('itemsSelected')}
              </span>
            </div>

            <button
              onClick={() => setSelectedIds([])}
              className="px-3.5 py-2 rounded-xl border border-[#C5D9C6] dark:border-[#24472D] hover:bg-white dark:hover:bg-[#1A241E] text-sm font-medium text-[#2E4A33] dark:text-[#A3C2A8] transition-colors cursor-pointer"
            >
              {t('deselectAll')}
            </button>
          </div>
        )}

        {/* TABLE CONTENT */}
        <div className="overflow-x-auto scrollbar-wide">
          <table className="w-full text-left border-collapse text-sm min-w-[650px]">
            <thead>
              <tr className="border-b border-[#F2F5F0] dark:border-[#202C22] text-[13px] font-semibold text-stone-700 dark:text-stone-300">
                <th className="py-3.5 px-4 w-10 text-center">
                  <button
                    onClick={toggleSelectAll}
                    aria-label="Select all users on this page"
                    className={`w-4 h-4 rounded flex items-center justify-center transition-all cursor-pointer mx-auto ${
                      isAllPaginatedSelected
                        ? 'bg-[#16A34A] dark:bg-[#B8FF3B] text-white dark:text-[#0C2417]'
                        : isSomePaginatedSelected
                        ? 'bg-emerald-100 dark:bg-[#163220] text-[#15803D] dark:text-[#B8FF3B]'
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
                    <span>{t('userProfile')}</span>
                    {sortField === 'name' ? (
                      sortOrder === 'asc' ? <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" /> : <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" />
                    ) : (
                      <ChevronsUpDown className="w-3.5 h-3.5 opacity-40 stroke-[2]" />
                    )}
                  </div>
                </th>
                <th
                  onClick={() => handleSort('role')}
                  className="py-3.5 px-4 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
                >
                  <div className="flex items-center space-x-1">
                    <span>{t('role')}</span>
                    {sortField === 'role' ? (
                      sortOrder === 'asc' ? <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" /> : <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" />
                    ) : (
                      <ChevronsUpDown className="w-3.5 h-3.5 opacity-40 stroke-[2]" />
                    )}
                  </div>
                </th>
                <th className="py-3.5 px-4">{language === 'id' ? 'Paket' : 'Plan Tier'}</th>
                <th className="py-3.5 px-4">{t('accountStatus')}</th>
                <th
                  onClick={() => handleSort('submissions')}
                  className="py-3.5 px-4 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
                >
                  <div className="flex items-center space-x-1">
                    <span>{t('foodRequests')}</span>
                    {sortField === 'submissions' ? (
                      sortOrder === 'asc' ? <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" /> : <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" />
                    ) : (
                      <ChevronsUpDown className="w-3.5 h-3.5 opacity-40 stroke-[2]" />
                    )}
                  </div>
                </th>
                <th
                  onClick={() => handleSort('created_at')}
                  className="py-3.5 px-6 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
                >
                  <div className="flex items-center space-x-1">
                    <span>{t('registrationDate')}</span>
                    {sortField === 'created_at' ? (
                      sortOrder === 'asc' ? <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" /> : <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B] stroke-[2.2]" />
                    ) : (
                      <ChevronsUpDown className="w-3.5 h-3.5 opacity-40 stroke-[2]" />
                    )}
                  </div>
                </th>
                <th className="py-3.5 px-4 text-right">{t('action')}</th>
              </tr>
            </thead>

            <tbody className="divide-y divide-[#F2F5F0] dark:divide-[#202C22]">
              {paginatedUsers.length === 0 ? (
                <tr>
                  <td colSpan={8} className="py-12 text-center text-sm text-stone-400 dark:text-stone-500">
                    No accounts found matching search criteria.
                  </td>
                </tr>
              ) : (
                paginatedUsers.map((u) => {
                  const isChecked = selectedIds.includes(u.id);
                  const submissionCount = userSubmissionCounts[u.id] || 0;

                  return (
                    <tr
                      key={u.id}
                      className={`hover:bg-[#F9FBF8] dark:hover:bg-[#19241D] transition-colors ${
                        isChecked ? 'bg-green-50/30 dark:bg-[#18231B]/50' : ''
                      }`}
                    >
                      <td className="py-3.5 px-4 text-center">
                        <button
                          onClick={() => toggleSelect(u.id)}
                          aria-label={`Select ${u.name}`}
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

                      <td className="py-3.5 px-4">
                        <div className="flex items-center space-x-3">
                          <div
                            className={`relative w-9 h-9 rounded-full flex items-center justify-center font-bold text-xs shrink-0 overflow-hidden ${
                              u.role === 'admin'
                                ? 'bg-[#0B2114] text-[#B8FF3B]'
                                : u.is_blocked
                                ? 'bg-rose-50 dark:bg-rose-950/50 text-rose-600 dark:text-rose-400'
                                : 'bg-emerald-50 dark:bg-[#163220] border border-emerald-200 dark:border-[#24472D] text-[#16A34A] dark:text-[#4ADE80]'
                            }`}
                          >
                            {u.avatar_url ? (
                              <img
                                src={u.avatar_url}
                                alt={u.name}
                                className="w-full h-full object-cover rounded-full absolute inset-0"
                                onError={(e) => {
                                  (e.currentTarget as HTMLElement).style.display = 'none';
                                }}
                              />
                            ) : null}
                            <span>{u.name?.[0]?.toUpperCase() || 'U'}</span>
                          </div>
                          <div>
                            <p className="font-semibold text-sm text-[#0B1B10] dark:text-[#F3F5EF]">
                              {u.name}
                            </p>
                            <p className="text-xs text-stone-500 dark:text-stone-400 font-medium truncate max-w-[220px]" title={u.email}>
                              {u.email || '—'}
                            </p>
                          </div>
                        </div>
                      </td>

                      <td className="py-3.5 px-4">
                        <span
                          className={`inline-flex items-center px-2.5 py-0.5 text-xs font-semibold rounded-full border ${
                            u.role === 'admin'
                              ? 'bg-[#0B1B10] border-[#0B1B10] text-[#B8FF3B] dark:bg-[#B8FF3B] dark:border-[#B8FF3B] dark:text-[#0C2417]'
                              : 'bg-[#F4F7F4] dark:bg-[#202820] text-[#5E6D61] dark:text-[#98A89A] border-[#DCE5DD] dark:border-[#2D382D]'
                          }`}
                        >
                          {u.role === 'admin' ? t('administrator') : t('member')}
                        </span>
                      </td>

                      <td className="py-3.5 px-4">
                        {u.is_premium ? (
                          <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-bold bg-[#0B1B10] text-[#4ADE80] dark:bg-[#B8FF3B] dark:text-[#0C2417]">
                            Calora Pro
                          </span>
                        ) : (
                          <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-[#F4F7F4] dark:bg-[#202820] text-[#5E6D61] dark:text-[#98A89A] border border-[#DCE5DD] dark:border-[#2D382D]">
                            {language === 'id' ? 'Gratis' : 'Free Tier'}
                          </span>
                        )}
                      </td>

                      <td className="py-3.5 px-4">
                        {u.is_blocked ? (
                          <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-rose-50 dark:bg-rose-950/30 text-rose-700 dark:text-rose-300 border border-rose-200 dark:border-rose-900/40">
                            <span className="w-1.5 h-1.5 rounded-full bg-rose-500 mr-1.5"></span>
                            {t('blocked')}
                          </span>
                        ) : (
                          <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-50 dark:bg-[#14331C] text-[#15803D] dark:text-[#4ADE80] border border-emerald-200 dark:border-[#24472D]">
                            <span className="w-1.5 h-1.5 rounded-full bg-[#16A34A] dark:bg-[#4ADE80] mr-1.5"></span>
                            {t('active')}
                          </span>
                        )}
                      </td>

                      <td className="py-3.5 px-4 font-bold text-sm text-[#0B1B10] dark:text-white">
                        {submissionCount}
                      </td>

                      <td className="py-3.5 px-6 text-[#6F7E72] dark:text-[#98A89A] font-medium text-xs">
                        {u.created_at ? new Date(u.created_at).toLocaleDateString() : 'Active member'}
                      </td>

                      {/* Action Column */}
                      <td className="py-3.5 px-4 text-right">
                        {u.role === 'admin' ? (
                          <span className="text-xs text-[#8E9B90] dark:text-[#6B7E6E] italic">
                            {t('administrator')}
                          </span>
                        ) : u.is_blocked ? (
                          <button
                            onClick={() => setTargetUserForBlock({ user: u, action: 'unblock' })}
                            className="inline-flex items-center space-x-1.5 px-3 py-1.5 rounded-full text-xs font-semibold bg-emerald-50 dark:bg-[#14331C] text-[#15803D] dark:text-[#4ADE80] hover:bg-emerald-100 dark:hover:bg-[#1A3F23] border border-emerald-200 dark:border-[#24472D] transition-colors cursor-pointer"
                            title={t('unblockUser')}
                          >
                            <CheckCircle2 className="w-3.5 h-3.5 stroke-[2]" />
                            <span>{t('unblockUser')}</span>
                          </button>
                        ) : (
                          <button
                            onClick={() => setTargetUserForBlock({ user: u, action: 'block' })}
                            className="inline-flex items-center space-x-1.5 px-3 py-1.5 rounded-full text-xs font-semibold bg-rose-50 dark:bg-rose-950/30 text-rose-700 dark:text-rose-300 hover:bg-rose-100 dark:hover:bg-rose-900/50 border border-rose-200 dark:border-rose-800 transition-colors cursor-pointer"
                            title={t('blockUser')}
                          >
                            <Ban className="w-3.5 h-3.5 stroke-[2]" />
                            <span>{t('blockUser')}</span>
                          </button>
                        )}
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>

        <Pagination
          currentPage={validCurrentPage}
          totalPages={totalPages}
          totalEntries={totalEntries}
          pageSize={pageSize}
          onPageChange={setCurrentPage}
          itemLabel={
            language === 'id' ? 'pengguna' : 'accounts'
          }
        />
      </div>

      {/* ── CONFIRMATION MODAL ────────────────────────────────────── */}
      {targetUserForBlock && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-xs p-4 animate-fade-in">
          <div className="bg-white dark:bg-[#141C17] border border-[#E9EFE8] dark:border-[#212E23] rounded-2xl max-w-md w-full p-6 shadow-xl space-y-4">
            <div className="flex items-center space-x-3">
              <div
                className={`w-10 h-10 rounded-full flex items-center justify-center shrink-0 ${
                  targetUserForBlock.action === 'block'
                    ? 'bg-rose-100 dark:bg-rose-950/60 text-rose-600 dark:text-rose-400'
                    : 'bg-emerald-100 dark:bg-emerald-950/60 text-emerald-600 dark:text-emerald-400'
                }`}
              >
                {targetUserForBlock.action === 'block' ? (
                  <Ban className="w-5 h-5 stroke-[2]" />
                ) : (
                  <CheckCircle2 className="w-5 h-5 stroke-[2]" />
                )}
              </div>
              <div>
                <h3 className="text-base font-bold text-[#111111] dark:text-[#F3F5EF]">
                  {targetUserForBlock.action === 'block'
                    ? t('confirmBlockUserTitle')
                    : t('confirmUnblockUserTitle')}
                </h3>
                <p className="text-xs text-gray-500 dark:text-gray-400">
                  {targetUserForBlock.user.name} ({targetUserForBlock.user.email || 'Member'})
                </p>
              </div>
            </div>

            <p className="text-xs text-gray-600 dark:text-gray-300 leading-relaxed">
              {targetUserForBlock.action === 'block'
                ? t('confirmBlockUserDesc')
                : t('confirmUnblockUserDesc')}
            </p>

            <div className="flex items-center justify-end space-x-2 pt-2">
              <button
                disabled={isActionSubmitting}
                onClick={() => setTargetUserForBlock(null)}
                className="px-4 py-2 rounded-xl border border-gray-200 dark:border-[#263226] text-xs font-semibold text-gray-700 dark:text-gray-300 hover:bg-gray-50 dark:hover:bg-[#1A241E] transition-colors cursor-pointer disabled:opacity-50"
              >
                {t('cancel')}
              </button>
              <button
                disabled={isActionSubmitting}
                onClick={handleExecuteBlockAction}
                className={`px-4 py-2 rounded-xl text-xs font-bold transition-all shadow-xs cursor-pointer disabled:opacity-50 flex items-center space-x-1.5 ${
                  targetUserForBlock.action === 'block'
                    ? 'bg-rose-600 hover:bg-rose-700 text-white'
                    : 'bg-[#16A34A] hover:bg-emerald-700 dark:bg-[#B8FF3B] dark:hover:bg-[#a6eb30] dark:text-[#0C2417] text-white'
                }`}
              >
                {isActionSubmitting ? (
                  <span>Processing...</span>
                ) : (
                  <>
                    {targetUserForBlock.action === 'block' ? (
                      <>
                        <Ban className="w-3.5 h-3.5 stroke-[2]" />
                        <span>{t('blockUser')}</span>
                      </>
                    ) : (
                      <>
                        <CheckCircle2 className="w-3.5 h-3.5 stroke-[2]" />
                        <span>{t('unblockUser')}</span>
                      </>
                    )}
                  </>
                )}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
