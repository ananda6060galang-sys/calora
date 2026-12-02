import React, { useState, useMemo } from 'react';
import { useAdmin } from '../../context/AdminContext';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';
import { FoodRequest } from '../../types';
import { Pagination } from '../ui/Pagination';
import { BulkRejectRequestModal } from '../modals/BulkRejectRequestModal';
import {
  RequestModerationConfirmModal,
  ModerationConfirmAction,
} from '../modals/RequestModerationConfirmModal';
import {
  Inbox,
  CheckCircle2,
  RotateCcw,
  XCircle,
  Search,
  ChevronUp,
  ChevronDown,
  ChevronsUpDown,
  X,
  Eye,
  Check,
  Minus,
  Trash2,
} from 'lucide-react';
import { formatTimeAgo } from '../../lib/utils';

interface ModerationQueueTableProps {
  onOpenRequestModal?: (req: FoodRequest) => void;
  selectedRequestId?: string | null;
  onSelectRequest?: (req: FoodRequest) => void;
  isFullPage?: boolean;
}

type SortField = 'food_name' | 'user_id' | 'calories' | 'status' | 'created_at';
type SortOrder = 'asc' | 'desc';

export const ModerationQueueTable: React.FC<ModerationQueueTableProps> = ({
  onOpenRequestModal,
  selectedRequestId,
  onSelectRequest,
  isFullPage = false,
}) => {
  const { requests, approveRequests, rejectRequests, deleteRequests, users, searchQuery } = useAdmin();
  const { t, language } = useThemeLanguage();

  const getSubmitterDisplayName = (req: FoodRequest) => {
    if (req.submitter_name && req.submitter_name !== 'Community Member') {
      return req.submitter_name;
    }
    const matched = users.find((u) => u.id === req.user_id);
    if (matched?.name) return matched.name;
    return req.submitter_name || 'Calora User';
  };

  const getSubmitterAvatar = (req: FoodRequest) => {
    if (req.submitter_avatar) return req.submitter_avatar;
    const matched = users.find((u) => u.id === req.user_id);
    return matched?.avatar_url;
  };

  const [selectedIds, setSelectedIds] = useState<string[]>([]);
  const [isBulkRejectModalOpen, setIsBulkRejectModalOpen] = useState<boolean>(false);
  const [confirmState, setConfirmState] = useState<{
    request: FoodRequest;
    action: ModerationConfirmAction;
  } | null>(null);

  // 1. SEARCHING STATE
  const [searchTerm, setSearchTerm] = useState('');

  // 2. FILTERING STATE
  const [statusFilter, setStatusFilter] = useState<
    'all' | 'pending' | 'needs_revision' | 'approved' | 'rejected'
  >('all');
  const [categoryFilter, setCategoryFilter] = useState<string>('all');

  // 3. SORTING STATE
  const [sortField, setSortField] = useState<SortField>('created_at');
  const [sortOrder, setSortOrder] = useState<SortOrder>('desc');

  // 4. PAGINATION STATE
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(isFullPage ? 10 : 5);

  const handleSort = (field: SortField) => {
    if (sortField === field) {
      setSortOrder(sortOrder === 'asc' ? 'desc' : 'asc');
    } else {
      setSortField(field);
      setSortOrder('asc');
    }
  };

  // Distinct categories from requests
  const categoriesList = useMemo(() => {
    const cats = new Set<string>();
    requests.forEach((r) => {
      const cat = r.category || r.category_name;
      if (cat) cats.add(cat);
    });
    return Array.from(cats);
  }, [requests]);

  // Counts for status tabs
  const pendingCount = useMemo(() => requests.filter((r) => r.status === 'pending').length, [requests]);
  const needsRevisionCount = useMemo(
    () => requests.filter((r) => r.status === 'needs_revision').length,
    [requests]
  );
  const approvedCount = useMemo(() => requests.filter((r) => r.status === 'approved').length, [requests]);
  const rejectedCount = useMemo(() => requests.filter((r) => r.status === 'rejected').length, [requests]);

  // Processed requests (Search, Filter, Sort)
  const processedRequests = useMemo(() => {
    const q = (searchTerm || searchQuery).toLowerCase().trim();
    return requests
      .filter((req) => {
        const matchesSearch =
          !q ||
          req.food_name.toLowerCase().includes(q) ||
          (req.submitter_name && req.submitter_name.toLowerCase().includes(q)) ||
          req.user_id.toLowerCase().includes(q) ||
          (req.category && req.category.toLowerCase().includes(q));

        const matchesStatus =
          statusFilter === 'all' ? true : req.status === statusFilter;

        const reqCategory = req.category || req.category_name;
        const matchesCategory =
          categoryFilter === 'all' ? true : reqCategory === categoryFilter;

        return matchesSearch && matchesStatus && matchesCategory;
      })
      .sort((a, b) => {
        let comparison = 0;
        if (sortField === 'food_name') {
          comparison = a.food_name.localeCompare(b.food_name);
        } else if (sortField === 'user_id') {
          const nameA = a.submitter_name || a.user_id;
          const nameB = b.submitter_name || b.user_id;
          comparison = nameA.localeCompare(nameB);
        } else if (sortField === 'calories') {
          comparison = a.calories - b.calories;
        } else if (sortField === 'status') {
          comparison = a.status.localeCompare(b.status);
        } else if (sortField === 'created_at') {
          comparison = new Date(a.created_at).getTime() - new Date(b.created_at).getTime();
        }
        return sortOrder === 'asc' ? comparison : -comparison;
      });
  }, [requests, searchTerm, searchQuery, statusFilter, categoryFilter, sortField, sortOrder]);

  // Pagination bounds
  const totalEntries = processedRequests.length;
  const totalPages = Math.max(1, Math.ceil(totalEntries / pageSize));
  const validCurrentPage = Math.min(currentPage, totalPages);

  const paginatedRequests = useMemo(() => {
    const startIndex = (validCurrentPage - 1) * pageSize;
    return processedRequests.slice(startIndex, startIndex + pageSize);
  }, [processedRequests, validCurrentPage, pageSize]);

  const paginatedIds = useMemo(() => paginatedRequests.map((r) => r.id), [paginatedRequests]);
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

  const selectedRequests = useMemo(() => {
    return requests.filter((r) => selectedIds.includes(r.id));
  }, [requests, selectedIds]);

  const pendingSelectedCount = selectedRequests.filter((r) => r.status === 'pending').length;

  const handleBulkApprove = async () => {
    const pendingIds = selectedRequests.filter((r) => r.status === 'pending').map((r) => r.id);
    if (pendingIds.length === 0) return;
    const msg =
      language === 'id'
        ? `Setujui ${pendingIds.length} pengajuan makanan terpilih dan terbitkan ke database publik?`
        : `Approve ${pendingIds.length} selected submissions and publish them to the public catalog?`;
    if (!window.confirm(msg)) return;
    await approveRequests(pendingIds);
    setSelectedIds([]);
  };

  const handleConfirmBulkReject = async (reason: string) => {
    await rejectRequests(selectedIds, reason);
    setSelectedIds([]);
  };

  const handleBulkDelete = async () => {
    if (window.confirm(`Hapus ${selectedIds.length} pengajuan dari database?`)) {
      await deleteRequests(selectedIds);
      setSelectedIds([]);
    }
  };

  return (
    <div className="bg-white dark:bg-[#141C17] rounded-[22px] sm:rounded-[24px] border border-[#EAEFE8] dark:border-[#212E23] shadow-xs overflow-hidden transition-colors duration-200">
      {/* ── TOOLBAR: CLEAN HEADER + UNIFIED FILTER ROW ──────────────── */}
      <div className="px-6 py-5 border-b border-[#EAECE8] dark:border-[#212E23] flex flex-col gap-4">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <div className="flex items-center space-x-2.5">
              <h3 className="text-base font-bold text-[#09090B] dark:text-[#FAFAFA] tracking-tight">
                {t('recentSubmissions')}
              </h3>
              {pendingCount > 0 && (
                <span className="px-2.5 py-0.5 rounded-md text-xs font-semibold bg-[#EBF7EA] dark:bg-[#152B1E] border border-[#CDE6CE] dark:border-[#24472D] text-[#16A34A] dark:text-[#4ADE80]">
                  {pendingCount} Pending
                </span>
              )}
            </div>
            <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] mt-1">
              {t('submissionsSubtitle')}
            </p>
          </div>

          {categoriesList.length > 0 && (
            <select
              value={categoryFilter}
              onChange={(e) => {
                setCategoryFilter(e.target.value);
                setCurrentPage(1);
              }}
              className="h-9 bg-white dark:bg-[#1A241E] border border-[#DCE5DD] dark:border-[#2D382D] rounded-xl px-3.5 text-xs font-semibold text-[#0B1B10] dark:text-[#E2EAE3] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#16A34A] dark:focus-visible:ring-[#B8FF3B] cursor-pointer"
            >
              <option value="all">All Categories</option>
              {categoriesList.map((c) => (
                <option key={c} value={c}>
                  {c}
                </option>
              ))}
            </select>
          )}
        </div>

        {/* Filter Row */}
        <div className="flex items-center flex-wrap gap-2.5">
          {!isFullPage && (
            <div className="relative">
              <Search className="w-4 h-4 text-[#6F7E72] dark:text-[#849686] absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none stroke-[1.8]" />
              <input
                type="text"
                value={searchTerm}
                onChange={(e) => {
                  setSearchTerm(e.target.value);
                  setCurrentPage(1);
                }}
                placeholder="Search dishes or users..."
                className="bg-[#F4F7F4] dark:bg-[#1A241E] border border-[#DCE5DD] dark:border-[#2D382D] text-xs text-[#0B1B10] dark:text-[#F3F5EF] placeholder-[#6F7E72] dark:placeholder-[#849686] rounded-xl pl-10 pr-8 py-2 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#16A34A] dark:focus-visible:ring-[#B8FF3B] w-52 sm:w-64 transition-colors"
              />
              {searchTerm && (
                <button
                  onClick={() => setSearchTerm('')}
                  className="absolute right-2.5 top-1/2 -translate-y-1/2 text-[#6F7E72] hover:text-[#0B1B10] dark:hover:text-white cursor-pointer"
                >
                  <X className="w-3.5 h-3.5 stroke-[2]" />
                </button>
              )}
            </div>
          )}

          {/* Status Filter Tabs (Clean Calora Segmented Control) */}
          <div className="inline-flex items-center space-x-1 p-1 bg-[#F4F7F4] dark:bg-[#202820] rounded-[12px] border border-[#DCE5DD] dark:border-[#2D382D] overflow-x-auto text-xs font-semibold">
            <button
              onClick={() => {
                setStatusFilter('all');
                setCurrentPage(1);
              }}
              className={`px-3.5 py-1.5 rounded-[9px] transition-colors cursor-pointer ${
                statusFilter === 'all'
                  ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                  : 'text-[#5E6D61] hover:text-[#0B1B10] dark:text-[#98A89A] dark:hover:text-white'
              }`}
            >
              All ({requests.length})
            </button>
            <button
              onClick={() => {
                setStatusFilter('pending');
                setCurrentPage(1);
              }}
              className={`px-3.5 py-1.5 rounded-[9px] transition-colors cursor-pointer ${
                statusFilter === 'pending'
                  ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                  : 'text-[#5E6D61] hover:text-[#0B1B10] dark:text-[#98A89A] dark:hover:text-white'
              }`}
            >
              {t('pendingTab')} ({pendingCount})
            </button>
            <button
              onClick={() => {
                setStatusFilter('needs_revision');
                setCurrentPage(1);
              }}
              className={`px-3.5 py-1.5 rounded-[9px] transition-colors cursor-pointer whitespace-nowrap ${
                statusFilter === 'needs_revision'
                  ? 'bg-amber-500 text-white font-bold'
                  : 'text-[#5E6D61] hover:text-[#0B1B10] dark:text-[#98A89A] dark:hover:text-white'
              }`}
            >
              {t('needsRevisionTab')} ({needsRevisionCount})
            </button>
            <button
              onClick={() => {
                setStatusFilter('approved');
                setCurrentPage(1);
              }}
              className={`px-3.5 py-1.5 rounded-[9px] transition-colors cursor-pointer ${
                statusFilter === 'approved'
                  ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                  : 'text-[#5E6D61] hover:text-[#0B1B10] dark:text-[#98A89A] dark:hover:text-white'
              }`}
            >
              {t('approvedTab')} ({approvedCount})
            </button>
            <button
              onClick={() => {
                setStatusFilter('rejected');
                setCurrentPage(1);
              }}
              className={`px-3.5 py-1.5 rounded-[9px] transition-colors cursor-pointer ${
                statusFilter === 'rejected'
                  ? 'bg-[#0B1B10] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417] font-bold'
                  : 'text-[#5E6D61] hover:text-[#0B1B10] dark:text-[#98A89A] dark:hover:text-white'
              }`}
            >
              {t('rejectedTab')} ({rejectedCount})
            </button>
          </div>
        </div>
      </div>

      {/* ── BULK ACTION BAR ───────────────────────────────────────── */}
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

          <div className="flex items-center space-x-2 flex-wrap gap-y-1.5">
            {pendingSelectedCount > 0 && (
              <>
                <button
                  onClick={handleBulkApprove}
                  className="px-4 py-2 rounded-lg bg-[#16A34A] hover:bg-emerald-700 text-white text-sm font-semibold flex items-center space-x-2 transition-colors cursor-pointer"
                >
                  <CheckCircle2 className="w-4 h-4 stroke-[2]" />
                  <span>{t('bulkApprove')} ({pendingSelectedCount})</span>
                </button>
                <button
                  onClick={() => setIsBulkRejectModalOpen(true)}
                  className="px-4 py-2 rounded-lg bg-white dark:bg-[#181E19] border border-[#DCE5DD] dark:border-[#2D382D] text-[#0B1B10] dark:text-white hover:bg-[#F4F7F4] text-sm font-semibold flex items-center space-x-2 transition-colors cursor-pointer"
                >
                  <XCircle className="w-4 h-4 stroke-[2]" />
                  <span>{t('bulkReject')}</span>
                </button>
              </>
            )}
            <button
              onClick={handleBulkDelete}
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

      {/* ── TABLE CONTENT (NUMBERING & SORTING) ──────────────────────── */}
      <div className="overflow-x-auto">
        <table className="w-full text-left border-collapse text-xs font-medium">
          <thead>
            <tr className="border-b border-[#EAECE8] dark:border-[#222D23] text-[13px] font-semibold text-stone-700 dark:text-stone-300 bg-gray-50/50 dark:bg-[#151C16]">
              {/* Checkbox Header */}
              <th className="py-3.5 px-4 w-10 text-center">
                <button
                  onClick={toggleSelectAll}
                  aria-label="Select all requests on this page"
                  className={`w-4 h-4 rounded flex items-center justify-center transition-all cursor-pointer mx-auto ${
                    isAllPaginatedSelected
                      ? 'bg-[#111111] dark:bg-white text-white dark:text-[#111111]'
                      : isSomePaginatedSelected
                      ? 'bg-gray-200 dark:bg-gray-700 text-gray-800 dark:text-white'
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

              {/* FOOD ITEM */}
              <th
                onClick={() => handleSort('food_name')}
                className="py-3.5 px-4 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
              >
                <div className="flex items-center space-x-1">
                  <span>{t('foodItem')}</span>
                  {sortField === 'food_name' ? (
                    sortOrder === 'asc' ? (
                      <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                    ) : (
                      <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                    )
                  ) : (
                    <ChevronsUpDown className="w-3.5 h-3.5 opacity-30" strokeWidth={1.8} />
                  )}
                </div>
              </th>

              {/* SUBMITTED BY (hidden in compact 8-col Master-Detail mode, shown in Food sub-line) */}
              {!isFullPage && (
                <th
                  onClick={() => handleSort('user_id')}
                  className="py-3.5 px-4 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
                >
                  <div className="flex items-center space-x-1">
                    <span>{t('submittedBy')}</span>
                    {sortField === 'user_id' ? (
                      sortOrder === 'asc' ? (
                        <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                      ) : (
                        <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                      )
                    ) : (
                      <ChevronsUpDown className="w-3.5 h-3.5 opacity-30" strokeWidth={1.8} />
                    )}
                  </div>
                </th>
              )}

              {/* CALORIES & MACROS */}
              <th
                onClick={() => handleSort('calories')}
                className="py-3.5 px-3 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
              >
                <div className="flex items-center space-x-1">
                  <span>{t('caloriesMacros')}</span>
                  {sortField === 'calories' ? (
                    sortOrder === 'asc' ? (
                      <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                    ) : (
                      <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                    )
                  ) : (
                    <ChevronsUpDown className="w-3.5 h-3.5 opacity-30" strokeWidth={1.8} />
                  )}
                </div>
              </th>

              {/* SUBMITTED DATE */}
              <th
                onClick={() => handleSort('created_at')}
                className="py-3.5 px-3 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors whitespace-nowrap"
              >
                <div className="flex items-center space-x-1">
                  <span>{t('dateCol')}</span>
                  {sortField === 'created_at' ? (
                    sortOrder === 'asc' ? (
                      <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                    ) : (
                      <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                    )
                  ) : (
                    <ChevronsUpDown className="w-3.5 h-3.5 opacity-30" strokeWidth={1.8} />
                  )}
                </div>
              </th>

              {/* STATUS */}
              <th
                onClick={() => handleSort('status')}
                className="py-3.5 px-3 cursor-pointer hover:text-black dark:hover:text-white select-none transition-colors"
              >
                <div className="flex items-center space-x-1">
                  <span>{t('status')}</span>
                  {sortField === 'status' ? (
                    sortOrder === 'asc' ? (
                      <ChevronUp className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                    ) : (
                      <ChevronDown className="w-3.5 h-3.5 text-[#16A34A] dark:text-[#B8FF3B]" strokeWidth={1.8} />
                    )
                  ) : (
                    <ChevronsUpDown className="w-3.5 h-3.5 opacity-30" strokeWidth={1.8} />
                  )}
                </div>
              </th>

              {/* ACTIONS */}
              <th className="py-3.5 px-3 sm:px-4 text-right whitespace-nowrap">{t('actionCol')}</th>
            </tr>
          </thead>

          <tbody className="divide-y divide-[#EAECE8] dark:divide-[#222D23]">
            {paginatedRequests.length === 0 ? (
              <tr>
                <td colSpan={isFullPage ? 6 : 7} className="py-12 text-center text-gray-400">
                  <div className="flex flex-col items-center justify-center space-y-2">
                    <Inbox className="w-8 h-8 opacity-40 text-gray-400" strokeWidth={1.8} />
                    <p className="font-semibold text-xs text-[#111111] dark:text-[#F3F5EF]">
                      {t('noRequestsFound')}
                    </p>
                    <p className="text-[11px] text-gray-400">
                      {t('noRequestsFilterHelp')}
                    </p>
                  </div>
                </td>
              </tr>
            ) : (
              paginatedRequests.map((req) => {
                const isChecked = selectedIds.includes(req.id);
                const isInspected = selectedRequestId === req.id;

                return (
                  <tr
                    key={req.id}
                    onClick={() => onSelectRequest?.(req)}
                    className={`transition-colors ${
                      onSelectRequest ? 'cursor-pointer' : ''
                    } ${
                      isInspected
                        ? 'bg-[#EEF6EE] dark:bg-[#16291B]'
                        : isChecked
                        ? 'bg-emerald-50/40 dark:bg-emerald-950/20 hover:bg-emerald-50/60 dark:hover:bg-emerald-950/30'
                        : 'hover:bg-[#FAFCFA] dark:hover:bg-[#19231B]'
                    }`}
                  >
                    {/* CHECKBOX CELL */}
                    <td className="py-3.5 px-4 text-center" onClick={(e) => e.stopPropagation()}>
                      <button
                        onClick={() => toggleSelect(req.id)}
                        aria-label={`Select ${req.food_name}`}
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

                    {/* FOOD ITEM */}
                    <td className="py-3.5 px-3">
                      <div>
                        <p className="font-bold text-sm text-[#111111] dark:text-[#F3F5EF] leading-tight">
                          {req.food_name}
                        </p>
                        <div className="flex items-center flex-wrap gap-x-1.5 text-xs text-stone-500 dark:text-stone-400 mt-1 font-medium">
                          <span>{req.serving_label}</span>
                          {(req.category || req.category_name) && (
                            <>
                              <span>·</span>
                              <span className="text-stone-600 dark:text-stone-300">
                                {req.category || req.category_name}
                              </span>
                            </>
                          )}
                          {isFullPage && (
                            <>
                              <span>·</span>
                              <span className="text-stone-600 dark:text-stone-300">
                                {getSubmitterDisplayName(req)}
                              </span>
                            </>
                          )}
                        </div>
                      </div>
                    </td>

                    {/* SUBMITTED BY */}
                    {!isFullPage && (
                      <td className="py-3.5 px-4 text-[#111111] dark:text-[#F3F5EF]">
                        <div className="flex items-center space-x-2.5">
                          <div className="relative w-8 h-8 rounded-full flex items-center justify-center font-bold text-xs shrink-0 bg-[#EDF4ED] dark:bg-[#163220] border border-[#CDE6CE] dark:border-[#24472D] text-[#15803D] dark:text-[#B8FF3B] overflow-hidden">
                            {getSubmitterAvatar(req) ? (
                              <img
                                src={getSubmitterAvatar(req)}
                                alt={getSubmitterDisplayName(req)}
                                className="w-full h-full object-cover rounded-full absolute inset-0"
                                onError={(e) => {
                                  (e.currentTarget as HTMLElement).style.display = 'none';
                                }}
                              />
                            ) : null}
                            <span>{getSubmitterDisplayName(req)?.[0]?.toUpperCase() || 'U'}</span>
                          </div>
                          <div>
                            <div className="font-semibold text-sm leading-tight text-stone-900 dark:text-white">
                              {getSubmitterDisplayName(req)}
                            </div>
                            <div className="text-xs text-stone-500 dark:text-stone-400 font-medium mt-0.5">
                              {req.submitter_name && req.submitter_name !== 'Community Member' ? 'Verified Member' : 'Mobile User'}
                            </div>
                          </div>
                        </div>
                      </td>
                    )}

                    {/* CALORIES & MACROS */}
                    <td className="py-3.5 px-3 whitespace-nowrap">
                      <div className="font-bold text-sm text-[#0B1B10] dark:text-[#F3F5EF]">
                        {req.calories} kcal
                      </div>
                      <div className="flex items-center space-x-1.5 text-xs text-[#6F7E72] dark:text-stone-400 mt-1 font-medium tabular-nums">
                        <span>{req.protein_g}g P</span>
                        <span>·</span>
                        <span>{req.carbs_g}g C</span>
                        <span>·</span>
                        <span>{req.fat_g}g F</span>
                      </div>
                    </td>

                    {/* DATE */}
                    <td className="py-3.5 px-3 text-stone-500 dark:text-stone-400 text-xs font-medium whitespace-nowrap">
                      {formatTimeAgo(req.created_at, language)}
                    </td>

                    {/* STATUS */}
                    <td className="py-3.5 px-3 whitespace-nowrap">
                      <span
                        className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold capitalize border ${
                          req.status === 'approved'
                            ? 'bg-emerald-50 border-emerald-200 text-[#15803D] dark:bg-[#14331C] dark:border-[#24472D] dark:text-[#4ADE80]'
                            : req.status === 'needs_revision'
                            ? 'bg-amber-50 border-amber-200 text-amber-700 dark:bg-amber-950/35 dark:border-amber-800/50 dark:text-amber-300'
                            : req.status === 'pending'
                            ? 'bg-[#F4F6F4] dark:bg-[#1E251F] text-[#3F4E43] dark:text-stone-300 border-[#DCE4DD] dark:border-[#2E382F]'
                            : 'bg-rose-50 dark:bg-rose-950/30 text-rose-700 dark:text-rose-300 border-rose-200 dark:border-rose-900/50'
                        }`}
                      >
                        {req.status === 'approved'
                          ? t('approvedStatus')
                          : req.status === 'needs_revision'
                          ? t('needsRevisionStatus')
                          : req.status === 'pending'
                          ? t('pendingStatus')
                          : t('rejectedStatus')}
                      </span>
                    </td>

                    {/* ACTIONS */}
                    <td
                      className="py-3.5 px-3 sm:px-4 text-right whitespace-nowrap"
                      onClick={(e) => e.stopPropagation()}
                    >
                      <div className="flex items-center justify-end space-x-1.5">
                        {(req.status === 'pending' || req.status === 'needs_revision') && (
                          <>
                            <button
                              type="button"
                              onClick={() => setConfirmState({ request: req, action: 'approve' })}
                              title={t('approveAndPublish')}
                              aria-label={`${t('approveAndPublish')} ${req.food_name}`}
                              className="w-8 h-8 rounded-full bg-emerald-50 dark:bg-[#14331C] border border-emerald-200 dark:border-[#24472D] text-[#16A34A] dark:text-[#3DDC84] hover:bg-[#16A34A] hover:text-white dark:hover:bg-[#3DDC84] dark:hover:text-[#0B1B10] flex items-center justify-center transition-colors cursor-pointer"
                            >
                              <CheckCircle2 className="w-4 h-4" strokeWidth={1.8} />
                            </button>
                            {req.status === 'pending' && (
                              <button
                                type="button"
                                onClick={() => setConfirmState({ request: req, action: 'needs_revision' })}
                                title={t('needsRevisionAction')}
                                aria-label={`${t('needsRevisionAction')} ${req.food_name}`}
                                className="w-8 h-8 rounded-full bg-amber-50 dark:bg-amber-950/35 border border-amber-200 dark:border-amber-800/50 text-amber-600 dark:text-amber-400 hover:bg-amber-500 hover:border-amber-500 hover:text-white flex items-center justify-center transition-colors cursor-pointer"
                              >
                                <RotateCcw className="w-4 h-4" strokeWidth={1.8} />
                              </button>
                            )}
                            <button
                              type="button"
                              onClick={() => setConfirmState({ request: req, action: 'reject' })}
                              title={t('rejectSubmission')}
                              aria-label={`${t('rejectSubmission')} ${req.food_name}`}
                              className="w-8 h-8 rounded-full bg-[#F4F7F4] dark:bg-[#1A241E] border border-[#DCE5DD] dark:border-[#2D382D] text-[#5E6D61] dark:text-[#98A89A] hover:bg-rose-50 hover:border-rose-200 hover:text-rose-600 flex items-center justify-center transition-colors cursor-pointer"
                            >
                              <XCircle className="w-4 h-4" strokeWidth={1.8} />
                            </button>
                          </>
                        )}
                        {onOpenRequestModal && (
                          <button
                            onClick={() => onOpenRequestModal(req)}
                            title="View details"
                            className="w-8 h-8 rounded-full bg-[#F4F7F4] dark:bg-[#1A241E] border border-[#DCE5DD] dark:border-[#2D382D] text-[#4E5C50] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white flex items-center justify-center transition-colors cursor-pointer"
                          >
                            <Eye className="w-4 h-4" strokeWidth={1.8} />
                          </button>
                        )}
                      </div>
                    </td>
                  </tr>
                );
              })
            )}
          </tbody>
        </table>
      </div>

      {/* ── UNIFIED PAGINATION BAR ────────────────────────────────── */}
      <Pagination
        currentPage={validCurrentPage}
        totalPages={totalPages}
        totalEntries={totalEntries}
        pageSize={pageSize}
        onPageChange={setCurrentPage}
        onPageSizeChange={(size) => {
          setPageSize(size);
          setCurrentPage(1);
        }}
        pageSizeOptions={[5, 10, 20]}
        itemLabel={t('entriesText')}
      />

      {/* Bulk Reject Modal */}
      <BulkRejectRequestModal
        isOpen={isBulkRejectModalOpen}
        count={selectedIds.length}
        onClose={() => setIsBulkRejectModalOpen(false)}
        onConfirm={handleConfirmBulkReject}
      />

      {/* Moderation Validation & Confirmation Modal */}
      <RequestModerationConfirmModal
        request={confirmState?.request ?? null}
        initialAction={confirmState?.action ?? 'approve'}
        isOpen={Boolean(confirmState)}
        onClose={() => setConfirmState(null)}
      />
    </div>
  );
};
