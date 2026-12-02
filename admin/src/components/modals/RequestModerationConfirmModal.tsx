import React, { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import { CheckCircle2, RotateCcw, XCircle, X, AlertTriangle } from 'lucide-react';
import { FoodRequest } from '../../types';
import { useAdmin } from '../../context/AdminContext';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';

export type ModerationConfirmAction = 'approve' | 'needs_revision' | 'reject';

interface RequestModerationConfirmModalProps {
  request: FoodRequest | null;
  initialAction: ModerationConfirmAction;
  isOpen: boolean;
  onClose: () => void;
  onCompleted?: (action: ModerationConfirmAction) => void;
}

export const RequestModerationConfirmModal: React.FC<RequestModerationConfirmModalProps> = ({
  request,
  initialAction,
  isOpen,
  onClose,
  onCompleted,
}) => {
  const { approveRequest, requestRevision, rejectRequest } = useAdmin();
  const { t, language } = useThemeLanguage();

  const [action, setAction] = useState<ModerationConfirmAction>(initialAction);
  const [reason, setReason] = useState('');
  const [validationError, setValidationError] = useState('');
  const [isSubmitting, setIsSubmitting] = useState(false);

  const defaultNotesByAction = {
    needs_revision:
      language === 'id'
        ? 'Mohon perbaiki takaran porsi dan nilai kalori/makro sesuai label kemasan.'
        : 'Please verify the serving size and update the calorie/macro breakdown.',
    reject:
      language === 'id'
        ? 'Data nutrisi tidak valid atau makanan sudah terdaftar di katalog.'
        : 'Nutritional breakdown does not meet verification standards or duplicates catalog.',
  };

  useEffect(() => {
    if (!isOpen) return;
    setAction(initialAction);
    setValidationError('');
    setIsSubmitting(false);
    if (initialAction === 'needs_revision') {
      setReason(defaultNotesByAction.needs_revision);
    } else if (initialAction === 'reject') {
      setReason(defaultNotesByAction.reject);
    } else {
      setReason('');
    }
  }, [isOpen, request?.id, initialAction, language]);

  if (!isOpen || !request) return null;

  const isApprove = action === 'approve';
  const isRevision = action === 'needs_revision';

  const quickChips = isRevision
    ? language === 'id'
      ? [
          'Periksa takaran porsi (gram/ml)',
          'Lengkapi nilai protein, karbohidrat, dan lemak',
          'Sesuaikan kalori agar konsisten dengan makro',
          'Perjelas nama makanan / merek kemasan',
        ]
      : [
          'Verify serving size (gram/ml)',
          'Complete protein, carbs, and fat values',
          'Recheck calories so macros stay consistent',
          'Clarify dish name or package brand',
        ]
    : language === 'id'
    ? [
        'Duplikat menu yang sudah ada di katalog',
        'Nilai kalori dan makro tidak realistis',
        'Bukan item makanan/minuman yang valid',
      ]
    : [
        'Duplicate of existing catalog item',
        'Unrealistic calorie or macro estimate',
        'Invalid or non-food submission',
      ];

  const switchModerationMode = (nextMode: 'needs_revision' | 'reject') => {
    setAction(nextMode);
    setValidationError('');
    const currentTrimmed = reason.trim();
    if (
      !currentTrimmed ||
      currentTrimmed === defaultNotesByAction.needs_revision ||
      currentTrimmed === defaultNotesByAction.reject
    ) {
      setReason(defaultNotesByAction[nextMode]);
    }
  };

  const handleConfirm = async (e: React.FormEvent) => {
    e.preventDefault();
    if (isSubmitting) return;

    if (!isApprove && !reason.trim()) {
      setValidationError(t('moderationReasonRequired'));
      return;
    }

    try {
      setIsSubmitting(true);
      setValidationError('');
      if (isApprove) {
        await approveRequest(request.id);
      } else if (isRevision) {
        await requestRevision(request.id, reason.trim());
      } else {
        await rejectRequest(request.id, reason.trim());
      }
      onCompleted?.(action);
      onClose();
    } catch (err: any) {
      setValidationError(err?.message || 'Failed to save moderation decision.');
    } finally {
      setIsSubmitting(false);
    }
  };

  return createPortal(
    <div
      className="fixed inset-0 z-50 flex items-center justify-center p-4 sm:p-6 bg-black/55 backdrop-blur-sm overflow-y-auto animate-fade-in"
      onClick={() => !isSubmitting && onClose()}
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-labelledby="moderation-confirm-title"
        onClick={(e) => e.stopPropagation()}
        className="bg-white dark:bg-[#141A15] w-full max-w-md rounded-[24px] shadow-2xl border border-[#DCE5DD] dark:border-[#243225] overflow-hidden my-auto"
      >
        {/* Header */}
        <div className="px-6 py-4 border-b border-[#EAECE8] dark:border-[#212E23] flex items-center justify-between">
          <div className="flex items-center space-x-3">
            <div
              className={`w-10 h-10 rounded-xl flex items-center justify-center border ${
                isApprove
                  ? 'bg-emerald-50 dark:bg-[#14331C] border-emerald-200 dark:border-[#24472D] text-[#16A34A] dark:text-[#3DDC84]'
                  : isRevision
                  ? 'bg-amber-50 dark:bg-amber-950/35 border-amber-200 dark:border-amber-800/50 text-amber-600 dark:text-amber-400'
                  : 'bg-rose-50 dark:bg-rose-950/35 border-rose-200 dark:border-rose-800/50 text-rose-600 dark:text-rose-400'
              }`}
            >
              {isApprove ? (
                <CheckCircle2 className="w-5 h-5" />
              ) : isRevision ? (
                <RotateCcw className="w-5 h-5" />
              ) : (
                <XCircle className="w-5 h-5" />
              )}
            </div>
            <div>
              <h3
                id="moderation-confirm-title"
                className="text-base font-bold text-[#0B1B10] dark:text-white leading-tight"
              >
                {isApprove
                  ? t('confirmApproveTitle')
                  : isRevision
                  ? t('confirmRevisionTitle')
                  : t('confirmRejectTitle')}
              </h3>
              <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] mt-0.5">
                {request.category || request.category_name || 'Food'} · {request.serving_label}
              </p>
            </div>
          </div>

          <button
            type="button"
            disabled={isSubmitting}
            onClick={onClose}
            aria-label={t('cancel')}
            className="w-8 h-8 rounded-lg bg-[#F4F7F4] dark:bg-[#1C241E] text-[#6F7E72] hover:text-[#0B1B10] dark:hover:text-white flex items-center justify-center transition-colors cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <form onSubmit={handleConfirm} className="p-6 space-y-4">
          {/* Submission Target Verification Card */}
          <div className="p-3.5 rounded-2xl bg-[#F4F7F4] dark:bg-[#1A241E] border border-[#DCE5DD] dark:border-[#2A372B] space-y-1.5">
            <div className="flex items-start justify-between gap-3">
              <p className="text-sm font-bold text-[#0B1B10] dark:text-white leading-snug">
                {request.food_name}
              </p>
              <span className="px-2.5 py-0.5 rounded-full bg-white dark:bg-[#141A15] border border-[#DCE5DD] dark:border-[#2D382D] text-xs font-bold text-[#0B1B10] dark:text-[#B8FF3B] shrink-0 tabular-nums">
                {request.calories} kcal
              </span>
            </div>
            <p className="text-xs text-[#5E6D61] dark:text-[#98A89A] tabular-nums">
              P {request.protein_g}g · C {request.carbs_g}g · F {request.fat_g}g
              {request.barcode ? ` · #${request.barcode}` : ''}
            </p>
          </div>

          {/* Description */}
          <p className="text-xs leading-relaxed text-[#4F5D52] dark:text-[#A9B8AB]">
            {isApprove
              ? t('confirmApproveDesc')
              : isRevision
              ? t('confirmRevisionDesc')
              : t('confirmRejectDesc')}
          </p>

          {/* Toggle Needs Revision vs Reject so Admin can revise instead of hard rejecting */}
          {!isApprove && (
            <div className="grid grid-cols-2 gap-1.5 p-1 rounded-xl bg-[#F4F7F4] dark:bg-[#1A241E] border border-[#DCE5DD] dark:border-[#2A372B]">
              <button
                type="button"
                disabled={isSubmitting}
                onClick={() => switchModerationMode('needs_revision')}
                className={`py-2 px-3 rounded-lg text-xs font-bold flex items-center justify-center space-x-1.5 transition-all cursor-pointer ${
                  isRevision
                    ? 'bg-amber-500 text-white shadow-xs'
                    : 'text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
                }`}
              >
                <RotateCcw className="w-3.5 h-3.5" />
                <span>{t('needsRevisionAction')}</span>
              </button>
              <button
                type="button"
                disabled={isSubmitting}
                onClick={() => switchModerationMode('reject')}
                className={`py-2 px-3 rounded-lg text-xs font-bold flex items-center justify-center space-x-1.5 transition-all cursor-pointer ${
                  !isRevision
                    ? 'bg-rose-600 text-white shadow-xs'
                    : 'text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
                }`}
              >
                <XCircle className="w-3.5 h-3.5" />
                <span>{t('rejectSubmission')}</span>
              </button>
            </div>
          )}

          {/* Notes / Feedback input for Revision or Reject */}
          {!isApprove && (
            <div className="space-y-2.5">
              <label className="text-xs font-semibold text-[#0B1B10] dark:text-stone-200 block">
                {isRevision ? t('revisionNotesPrompt') : t('rejectReasonPrompt')}
              </label>

              <div className="flex flex-wrap gap-1.5">
                {quickChips.map((chip) => (
                  <button
                    key={chip}
                    type="button"
                    disabled={isSubmitting}
                    onClick={() => {
                      setReason(chip);
                      setValidationError('');
                    }}
                    className={`text-[11px] px-2.5 py-1 rounded-full border transition-colors cursor-pointer ${
                      reason.trim() === chip
                        ? isRevision
                          ? 'bg-amber-500 border-amber-500 text-white font-semibold'
                          : 'bg-rose-600 border-rose-600 text-white font-semibold'
                        : 'bg-[#F4F7F4] dark:bg-[#1A241E] border-[#DCE5DD] dark:border-[#2D382D] text-[#3F4E43] dark:text-[#B9C7BB] hover:border-[#9EB2A0]'
                    }`}
                  >
                    {chip}
                  </button>
                ))}
              </div>

              <textarea
                value={reason}
                onChange={(e) => {
                  setReason(e.target.value);
                  if (validationError) setValidationError('');
                }}
                rows={3}
                disabled={isSubmitting}
                placeholder={
                  isRevision
                    ? language === 'id'
                      ? 'Jelaskan bagian mana yang perlu diperbaiki pengguna...'
                      : 'Explain what the contributor should fix before resubmitting...'
                    : language === 'id'
                    ? 'Jelaskan alasan penolakan...'
                    : 'Explain why this submission is rejected...'
                }
                className="w-full text-xs p-3 rounded-xl border border-[#DCE5DD] dark:border-[#2D382D] bg-[#F8FAF8] dark:bg-[#1A241E] text-[#0B1B10] dark:text-white placeholder-[#7A887C] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#16A34A] dark:focus-visible:ring-[#B8FF3B]"
              />
            </div>
          )}

          {validationError && (
            <div className="p-2.5 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/50 text-xs text-rose-700 dark:text-rose-300 flex items-center space-x-2">
              <AlertTriangle className="w-4 h-4 shrink-0" />
              <span>{validationError}</span>
            </div>
          )}

          {/* Footer Buttons */}
          <div className="flex items-center justify-end space-x-2.5 pt-2">
            <button
              type="button"
              disabled={isSubmitting}
              onClick={onClose}
              className="px-4 py-2.5 rounded-xl text-xs sm:text-sm font-semibold text-[#5E6D61] dark:text-[#A9B8AB] hover:bg-[#F4F7F4] dark:hover:bg-[#1E2720] transition-colors cursor-pointer"
            >
              {t('cancel')}
            </button>
            <button
              type="submit"
              disabled={isSubmitting}
              className={`px-5 py-2.5 rounded-xl text-xs sm:text-sm font-bold flex items-center space-x-1.5 transition-colors cursor-pointer disabled:opacity-60 ${
                isApprove
                  ? 'bg-[#16A34A] hover:bg-emerald-700 text-white'
                  : isRevision
                  ? 'bg-amber-500 hover:bg-amber-600 text-white'
                  : 'bg-rose-600 hover:bg-rose-700 text-white'
              }`}
            >
              {isApprove ? (
                <CheckCircle2 className="w-4 h-4" />
              ) : isRevision ? (
                <RotateCcw className="w-4 h-4" />
              ) : (
                <XCircle className="w-4 h-4" />
              )}
              <span>
                {isSubmitting
                  ? '...'
                  : isApprove
                  ? t('confirmApproveBtn')
                  : isRevision
                  ? t('confirmRevisionBtn')
                  : t('confirmRejectBtn')}
              </span>
            </button>
          </div>
        </form>
      </div>
    </div>,
    document.body
  );
};
